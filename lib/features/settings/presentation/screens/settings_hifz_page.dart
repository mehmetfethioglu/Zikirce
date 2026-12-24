import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../ezber/presentation/screens/hafizlik_tracker_screen.dart';
import '../../../ezber/presentation/screens/hifz_refik_circle_screen.dart';
import '../../../ezber/presentation/widgets/hifz_curriculum_wizard_sheet.dart';
import '../../../ezber/presentation/widgets/hifz_local_model_manager_sheet.dart';
import '../../../ezber/presentation/widgets/hifz_progress_share_sheet.dart';
import '../../../ezber/presentation/widgets/hifz_reminder_settings_sheet.dart';
import '../../../ezber/presentation/widgets/memorization_dialogs.dart';
import '../../../ezber/providers/ezber_providers.dart';
import '../../../ezber/providers/hifz_local_ai_providers.dart';
import '../../../ezber/providers/hifz_ui_prefs_provider.dart';
import '../widgets/settings_ios_list_kit.dart';

/// Program, bildirim, defter/paylaşım ve isteğe bağlı görünüm ayarları tek merkezde.
class SettingsHifzPage extends ConsumerWidget {
  const SettingsHifzPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(hifzDailyQueueProvider).valueOrNull;
    final activeEngineLabel =
        ref.watch(hifzLocalModelStateProvider.select((s) => s.activeEngineLabel));
    final uiPrefs = ref.watch(hifzUiPrefsProvider);
    final uiPrefsNotifier = ref.read(hifzUiPrefsProvider.notifier);
    final ezberNotifier = ref.read(ezberNotifierProvider);
    final isConfigured = queue?.config.isConfigured == true;

    return SettingsDetailScaffold(
      title: 'Hafızlık Ayarları',
      children: [
        const SettingsSectionLabel(title: 'Program & Planlama'),
        SettingsGroupedCard(
          children: [
            SettingsNavigationTile(
              icon: Icons.tune_rounded,
              iconBgColor: const Color(0xFF0D9488),
              title: isConfigured ? 'Programı Düzenle' : 'Hafızlık Programı Kur',
              subtitle: 'Usul, günlük hedef sayfa ve başlangıç cüzü',
              trailingText: queue?.config.method.title,
              onTap: () => HifzCurriculumWizardSheet.show(context),
            ),
            SettingsNavigationTile(
              icon: Icons.add_circle_outline_rounded,
              iconBgColor: const Color(0xFF10B981),
              title: 'Ezber Sayfası Ekle',
              subtitle: 'Manuel olarak yeni sayfa ekle',
              onTap: () => MemorizationDialogs.showAddPage(
                context,
                ezberNotifier,
                initialPage: queue?.hamPageId ?? 582,
              ),
            ),
            if (queue != null && queue.hasRebalanceSuggestion)
              SettingsNavigationTile(
                icon: Icons.balance_rounded,
                iconBgColor: const Color(0xFFD97706),
                title: 'Gecikmiş Tekrarları Dengele',
                subtitle: 'Birikmiş tekrar yükünü sonraki günlere yay',
                trailingText: '${queue.overdueCount} sayfa',
                onTap: () async {
                  final balanced = await ezberNotifier
                      .rebalanceOverdueReviews(queue.hasDuePages);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(
                      SnackBar(
                        content: Text('$balanced gecikmiş tekrar dengelendi.'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                },
              ),
          ],
        ),
        const SettingsSectionLabel(title: 'Bildirimler'),
        SettingsGroupedCard(
          children: [
            SettingsNavigationTile(
              icon: Icons.notifications_active_rounded,
              iconBgColor: const Color(0xFFFF3B30),
              title: 'Hafızlık Hatırlatıcıları',
              subtitle: 'Günlük ezber ve tekrar bildirim saatleri',
              onTap: () => HifzReminderSettingsSheet.show(context),
            ),
          ],
        ),
        const SettingsSectionLabel(title: 'Yapay Zekâ & Çevrimdışı Analiz'),
        SettingsGroupedCard(
          children: [
            SettingsNavigationTile(
              icon: Icons.memory_rounded,
              iconBgColor: const Color(0xFF059669),
              title: 'Çevrimdışı Yapay Zekâ Motoru',
              subtitle: 'Muaalem Fonem/Tecvid & Kur’an Ses Modelleri',
              trailingText: activeEngineLabel,
              onTap: () => HifzLocalModelManagerSheet.show(context),
            ),
          ],
        ),
        const SettingsSectionLabel(title: 'Defter & Paylaşım'),
        SettingsGroupedCard(
          children: [
            SettingsNavigationTile(
              icon: Icons.checklist_rtl_rounded,
              iconBgColor: const Color(0xFF0284C7),
              title: 'Günlük Hâfızlık Defteri',
              subtitle: 'Ham, Pişmiş ve Has günlük vird çizelgesi',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const HafizlikTrackerScreen(),
                ),
              ),
            ),
            SettingsNavigationTile(
              icon: Icons.group_rounded,
              iconBgColor: const Color(0xFF5856D6),
              title: 'Refik Halkası',
              subtitle: 'Arkadaşlarla arz ve karşılıklı takip',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const HifzRefikCircleScreen(),
                ),
              ),
            ),
            SettingsNavigationTile(
              icon: Icons.ios_share_rounded,
              iconBgColor: const Color(0xFF34C759),
              title: 'İlerlemeyi Paylaş',
              subtitle: 'Hafızlık kartı ve ilerleme özeti paylaş',
              onTap: () {
                if (queue != null) {
                  HifzProgressShareSheet.show(context, queue: queue);
                }
              },
            ),
          ],
        ),
        const SettingsSectionLabel(title: 'Ana Ekran Görünümü'),
        SettingsGroupedCard(
          children: [
            SettingsSwitchTile(
              icon: Icons.psychology_rounded,
              iconBgColor: const Color(0xFF0A84FF),
              title: 'Gelişmiş FSRS Tekrar Listesini Göster',
              subtitle: 'Tüm sayfaların hafıza stabilitesi listesini ana ekranda açar',
              value: uiPrefs.showFsrsList,
              onChanged: uiPrefsNotifier.setShowFsrsList,
            ),
            SettingsSwitchTile(
              icon: Icons.handshake_rounded,
              iconBgColor: const Color(0xFF5E5CE6),
              title: 'Refik Halkasını Ana Ekranda Göster',
              subtitle: 'Refik kısayolunu Hafızlık ekranının altında gösterir',
              value: uiPrefs.showRefikOnHome,
              onChanged: uiPrefsNotifier.setShowRefikOnHome,
            ),
            SettingsSwitchTile(
              icon: Icons.menu_book_rounded,
              iconBgColor: const Color(0xFFFF9500),
              title: 'Serbest Sayfa Seçiciyi Ana Ekranda Göster',
              subtitle: '1–604 arası serbest sayfa başlatıcıyı ana ekranda gösterir',
              value: uiPrefs.showFreePagePicker,
              onChanged: uiPrefsNotifier.setShowFreePagePicker,
            ),
          ],
        ),
      ],
    );
  }
}
