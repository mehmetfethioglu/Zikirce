import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../data/models/player_progress.dart';
import '../../../monetization/presentation/widgets/cuhela_plus_sheet.dart';
import '../../../monetization/state/monetization_controller.dart';
import '../../../onboarding/presentation/screens/welcome_onboarding_screen.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../release_notes/domain/release_notes_catalog.dart';
import '../../../release_notes/presentation/widgets/release_notes_sheet.dart';

class SettingsMembershipCard extends ConsumerWidget {
  const SettingsMembershipCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final monState = ref.watch(monetizationControllerProvider);
    final ent = monState.entitlement;
    final isPlus = ent.isPlusActive;
    final expMs = ent.expiresAtEpochMs;
    final plusSubtitle = !isPlus
        ? 'Çevrimdışı ses paketi, SM-2 kampı & 23 eser'
        : (expMs == null
            ? 'Ömür Boyu Aktif • Tüm özellikler açık'
            : (() {
                final dt = DateTime.fromMillisecondsSinceEpoch(expMs);
                final dd = dt.day.toString().padLeft(2, '0');
                final mm = dt.month.toString().padLeft(2, '0');
                return '$dd.$mm.${dt.year} tarihine kadar aktif';
              })());

    return GameTactileCard(
      padding: EdgeInsets.zero,
      borderRadius: 16,
      elevationDepth: 2,
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.workspace_premium_rounded, color: palette.coral),
            title: const Text('Cühela Plus'),
            subtitle: Text(plusSubtitle),
            trailing: Icon(Icons.chevron_right_rounded, color: palette.inkMuted),
            onTap: () => showCuhelaPlusSheet(context),
          ),
          Divider(color: palette.border),
          ListTile(
            leading: Icon(Icons.restore_rounded, color: palette.accent),
            title: const Text('Satın Alımları Geri Yükle'),
            subtitle: const Text('Önceki mağaza aboneliklerini senkronize et'),
            onTap: monState.isBusy
                ? null
                : () async {
                    final res = await ref
                        .read(monetizationControllerProvider.notifier)
                        .restorePurchases();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(res.message)),
                    );
                  },
          ),
        ],
      ),
    );
  }
}

class SettingsGameplayCard extends StatelessWidget {
  const SettingsGameplayCard({
    super.key,
    required this.progress,
    required this.controller,
  });

  final PlayerProgress progress;
  final ProgressController controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GameTactileCard(
      padding: EdgeInsets.zero,
      borderRadius: 16,
      elevationDepth: 2,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Varsayılan Oturum',
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        'Her oturumda çözülecek vecize sayısı',
                        style: TextStyle(fontSize: 12.5, color: palette.inkMuted),
                      ),
                    ],
                  ),
                ),
                for (final count in const [3, 4, 5, 6])
                  Padding(
                    padding: const EdgeInsets.only(left: 5),
                    child: InkWell(
                      onTap: () => controller.setSessionQuoteCount(count),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: progress.selectedSessionQuoteCount == count
                              ? palette.arenaGold
                              : palette.surfaceMuted,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: progress.selectedSessionQuoteCount == count
                                ? palette.inkOutline
                                : palette.border,
                          ),
                        ),
                        child: Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                            color: palette.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Divider(color: palette.border),
          SwitchListTile.adaptive(
            title: const Text('Büyük Yazı Boyutu'),
            subtitle: const Text('Vecize ve ipucu metinlerini büyüt'),
            value: progress.largeTextEnabled,
            onChanged: controller.setLargeTextEnabled,
          ),
          Divider(color: palette.border),
          SwitchListTile.adaptive(
            title: const Text('Otomatik Anlam Yankısı'),
            subtitle: const Text('Kelime bulunca anlam kartını anında göster'),
            value: progress.autoMeaningEcho,
            onChanged: controller.setAutoMeaningEcho,
          ),
        ],
      ),
    );
  }
}

class SettingsLegalSupportCard extends StatelessWidget {
  const SettingsLegalSupportCard({super.key});

  Future<void> _launchPortal(BuildContext context, String hash) async {
    final uri = Uri.parse('$kCuhelaPortalBaseUrl/#$hash');
    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Bağlantı: $uri')),
        );
      }
    } on Exception catch (error) {
      debugPrint('Portal launch skipped: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GameTactileCard(
      padding: EdgeInsets.zero,
      borderRadius: 16,
      elevationDepth: 2,
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.new_releases_outlined, color: palette.accent),
            title: const Text('Sürüm Notları'),
            subtitle: const Text('v$kCurrentAppVersion yeniliklerini gör'),
            trailing: Icon(Icons.chevron_right_rounded, color: palette.inkMuted),
            onTap: () => showReleaseNotesSheet(context, showHistory: true),
          ),
          Divider(color: palette.border),
          ListTile(
            leading: Icon(Icons.waving_hand_outlined, color: palette.arenaGold),
            title: const Text('Karşılama Turu'),
            subtitle: const Text('Tanıtım ekranını tekrar izle'),
            trailing: Icon(Icons.chevron_right_rounded, color: palette.inkMuted),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const WelcomeOnboardingScreen(isReplay: true),
              ),
            ),
          ),
          Divider(color: palette.border),
          ListTile(
            leading: Icon(Icons.privacy_tip_outlined, color: palette.accent),
            title: const Text('Gizlilik Politikası'),
            subtitle: const Text('Veri güvenliği ve gizlilik esasları'),
            trailing: Icon(Icons.open_in_new_rounded, size: 18, color: palette.inkMuted),
            onTap: () => _launchPortal(context, 'gizlilik'),
          ),
          Divider(color: palette.border),
          ListTile(
            leading: Icon(Icons.support_agent_rounded, color: palette.warm),
            title: const Text('Destek & SSS'),
            subtitle: const Text('Yardım merkezi ve geri bildirim'),
            trailing: Icon(Icons.open_in_new_rounded, size: 18, color: palette.inkMuted),
            onTap: () => _launchPortal(context, 'destek'),
          ),
        ],
      ),
    );
  }
}
