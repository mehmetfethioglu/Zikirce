import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/hifz_local_model_catalog.dart';
import '../../providers/ezber_providers.dart';
import '../../providers/hifz_local_ai_providers.dart';
import '../screens/hifz_digital_hoca_screen.dart';
import 'hifz_local_model_pack_card.dart';

/// Modal bottom sheet for downloading, verifying, switching, and deleting offline Hifz AI packs.
/// Displays mandatory QML v1.0 advisory (AR/TR/EN) prior to Muaalem download/activation.
class HifzLocalModelManagerSheet extends ConsumerWidget {
  final bool showQuickTestButton;

  const HifzLocalModelManagerSheet({
    super.key,
    this.showQuickTestButton = true,
  });

  static Future<void> show(
    BuildContext context, {
    bool showQuickTestButton = true,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => HifzLocalModelManagerSheet(
        showQuickTestButton: showQuickTestButton,
      ),
    );
  }

  static Future<bool> showQmlAdvisoryDialog(BuildContext context) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.info_outline_rounded, color: Color(0xFFD97706)),
            SizedBox(width: 8),
            Expanded(child: Text('Yapay Zekâ Uyarısı (QML v1.0)', style: TextStyle(fontSize: 16))),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Directionality(
                textDirection: TextDirection.rtl,
                child: Text(
                  HifzLocalModelCatalog.qmlAdvisoryArabic,
                  style: TextStyle(fontSize: 14, height: 1.55, fontWeight: FontWeight.w600),
                ),
              ),
              Divider(height: 20),
              Text(
                HifzLocalModelCatalog.qmlAdvisoryTurkish,
                style: TextStyle(fontSize: 13, height: 1.45),
              ),
              SizedBox(height: 10),
              Text(
                HifzLocalModelCatalog.qmlAdvisoryEnglish,
                style: TextStyle(fontSize: 12, height: 1.4, color: Colors.grey),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const Key('qml_advisory_cancel_btn'),
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            key: const Key('qml_advisory_accept_btn'),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF059669),
              foregroundColor: Colors.white,
            ),
            child: const Text('Okudum, Anladım'),
          ),
        ],
      ),
    );
    return accepted == true;
  }

  Future<bool> _ensureQmlAccepted(
    BuildContext context,
    WidgetRef ref,
    HifzLocalModelPack pack,
    bool alreadyAccepted,
  ) async {
    if (!pack.requiresQmlAdvisory || alreadyAccepted) return true;
    final ok = await showQmlAdvisoryDialog(context);
    if (!ok) return false;
    await ref.read(hifzLocalModelStateProvider.notifier).acceptQmlAdvisory();
    return true;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF141D19) : const Color(0xFFF6FAF8);
    final cardBg = isDark ? const Color(0xFF1D2923) : Colors.white;
    final border = isDark ? const Color(0xFF2D3F37) : const Color(0xFFD9E5E0);
    final primaryText = isDark ? const Color(0xFFEAF2EE) : const Color(0xFF1E2B27);
    final secondaryText = isDark ? const Color(0xFF9EB3AA) : const Color(0xFF536962);

    final state = ref.watch(hifzLocalModelStateProvider);
    final notifier = ref.read(hifzLocalModelStateProvider.notifier);

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 10, 8),
            child: Row(
              children: [
                const Icon(Icons.memory_rounded, color: Color(0xFF059669)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Çevrimdışı Yapay Zekâ Motoru',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryText),
                      ),
                      Text(
                        'Etkin: ${state.activeEngineLabel}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF059669), fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: secondaryText),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: const Color(0xFF059669).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF059669).withValues(alpha: 0.25)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.verified_user_outlined, size: 18, color: Color(0xFF059669)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Ses cihazdan çıkmaz. Modeller isteğe bağlı indirilir ve SHA-256 ile doğrulanır.',
                          style: TextStyle(fontSize: 12, color: Color(0xFF047857)),
                        ),
                      ),
                    ],
                  ),
                ),
                if (showQuickTestButton) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      key: const Key('model_mgr_open_digital_hoca_btn'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.mic_rounded, size: 19),
                      label: const Text(
                        '🎙️ Dijital Hoca ile Test Et',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                      ),
                      onPressed: () {
                        final targetPage =
                            ref.read(hifzDailyQueueProvider).valueOrNull?.hamPageId ?? 604;
                        final nav = Navigator.of(context, rootNavigator: true);
                        Navigator.of(context).pop();
                        nav.push(
                          MaterialPageRoute<void>(
                            builder: (_) => HifzDigitalHocaScreen(pageNumber: targetPage),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                if (state.errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      state.errorMessage!,
                      style: const TextStyle(fontSize: 12, color: Color(0xFFB91C1C)),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  'Motor Tercihi',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: secondaryText),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <HifzEnginePreference>[
                    HifzEnginePreference.auto,
                    HifzEnginePreference.platformNative,
                    for (final id in state.installedPackIds)
                      HifzEnginePreference.values.firstWhere((e) => e.mappedPackId == id),
                  ].map((pref) {
                    return ChoiceChip(
                      label: Text(pref.label, style: const TextStyle(fontSize: 11.5)),
                      selected: state.preference == pref,
                      selectedColor: const Color(0xFF059669).withValues(alpha: 0.2),
                      onSelected: (_) => notifier.setPreference(pref),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Text(
                  'Yerel Model Paketleri',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: secondaryText),
                ),
                const SizedBox(height: 8),
                for (final pack in HifzLocalModelCatalog.packs)
                  HifzLocalModelPackCard(
                    pack: pack,
                    isInstalled: state.installedPackIds.contains(pack.id),
                    isActive: state.effectivePackId == pack.id,
                    isDownloadingThis: state.activeDownloadPackId == pack.id,
                    anyDownloading: state.isDownloading,
                    downloadProgress: state.downloadProgress,
                    downloadStatus: state.downloadStatusText,
                    cardBg: cardBg,
                    border: border,
                    primaryText: primaryText,
                    secondaryText: secondaryText,
                    onDownload: () async {
                      final ok = await _ensureQmlAccepted(context, ref, pack, state.qmlAdvisoryAccepted);
                      if (!ok) return;
                      await notifier.downloadPack(pack.id);
                    },
                    onCancel: notifier.cancelDownload,
                    onUse: () async {
                      final ok = await _ensureQmlAccepted(context, ref, pack, state.qmlAdvisoryAccepted);
                      if (!ok) return;
                      final pref = HifzEnginePreference.values.firstWhere((e) => e.mappedPackId == pack.id);
                      await notifier.setPreference(pref);
                    },
                    onDelete: () => notifier.deletePack(pack.id),
                  ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: ExpansionTile(
                    key: const Key('qml_info_tile'),
                    title: Text(
                      'Yapay Zekâ Bilgilendirmesi & Lisanslar',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: primaryText),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    children: [
                      const Directionality(
                        textDirection: TextDirection.rtl,
                        child: Text(
                          HifzLocalModelCatalog.qmlAdvisoryArabic,
                          style: TextStyle(fontSize: 12.5, height: 1.5),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        HifzLocalModelCatalog.qmlAdvisoryTurkish,
                        style: TextStyle(fontSize: 12, height: 1.4, color: secondaryText),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        HifzLocalModelCatalog.attributionSummary,
                        style: TextStyle(fontSize: 11.5, height: 1.4, color: secondaryText),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
