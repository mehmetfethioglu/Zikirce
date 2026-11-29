import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/services/backup_restore_service.dart';
import '../../../core/services/changelog_service.dart';
import '../../../core/services/reading_notification_service.dart';
import '../../bookshelf/presentation/providers/bookshelf_provider.dart';
import '../../marginalia/presentation/widgets/dictionary_sheet.dart';
import '../../subscription/presentation/providers/subscription_provider.dart';
import '../../subscription/presentation/widgets/tahrir_pro_sheet.dart';

/// Atomic Settings card for daily reading goals, smart streak reminders, and home widget pinning.
class SettingsGoalsCard extends ConsumerWidget {
  const SettingsGoalsCard({super.key});

  static const List<int> _goalOptions = [10, 15, 20, 30, 45, 60];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final dailyGoalMinutes = ref.watch(
      bookshelfProvider.select((s) => s.habitProfile?.dailyGoalMinutes ?? 20),
    );
    final isPro = ref.watch(subscriptionProvider.select((s) => s.isPro));
    final notifState = ref.watch(readingNotificationProvider);
    final notifNotifier = ref.read(readingNotificationProvider.notifier);

    return Card(
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.timer_outlined, color: theme.colorScheme.primary),
            title: Text('Günlük Okuma Hedefi',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: Text('Her gün $dailyGoalMinutes dakika okuma',
                style: GoogleFonts.inter(fontSize: 12)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$dailyGoalMinutes dk',
                    style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.primary)),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
              ],
            ),
            onTap: () => _showDailyGoalSheet(context, ref, dailyGoalMinutes),
          ),
          const Divider(height: 1),
          SwitchListTile.adaptive(
            secondary: Icon(Icons.notifications_none_rounded,
                color: theme.colorScheme.primary),
            title: Text('Akıllı Seri Hatırlatıcısı',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: Text(
              'Hedef tamamlanmadıysa ${notifState.formattedReminderTime} saatinde hatırlat',
              style: GoogleFonts.inter(fontSize: 12),
            ),
            value: notifState.isEnabled,
            onChanged: notifNotifier.setEnabled,
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.widgets_outlined, color: theme.colorScheme.primary),
            title: Text('Ana Ekran Widget’ı Ekle',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: Text('Seri ve aktif eseri telefon ana ekranına sabitle',
                style: GoogleFonts.inter(fontSize: 12)),
            trailing: Icon(Icons.add_to_home_screen_rounded,
                size: 20, color: theme.colorScheme.primary),
            onTap: () => _pinHomeWidget(context, isPro, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _pinHomeWidget(
    BuildContext context,
    bool isPro,
    WidgetRef ref,
  ) async {
    if (!isPro) {
      TahrirProSheet.show(context);
      return;
    }
    final pinned = await ref
        .read(readingNotificationProvider.notifier)
        .requestPinHomeScreenWidget();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            pinned
                ? 'Tahrir Ana Ekran Widget’ı eklendi!'
                : 'Ana ekrana basılı tutup Widget’lar > Tahrir seçerek ekleyebilirsiniz.',
          ),
        ),
      );
    }
  }

  void _showDailyGoalSheet(BuildContext context, WidgetRef ref, int currentGoal) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outline.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Günlük Okuma Hedefi',
                  style: GoogleFonts.literata(
                      fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(
                'Okuma serinizi korumak için her gün hedeflediğiniz süreyi seçin.',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _goalOptions.map((mins) {
                  return ChoiceChip(
                    label: Text('$mins dk'),
                    selected: mins == currentGoal,
                    onSelected: (_) async {
                      Navigator.pop(ctx);
                      await ref.read(habitRepositoryProvider).setDailyGoal(mins);
                      await ref.read(bookshelfProvider.notifier).loadBooks();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Günlük okuma hedefi $mins dakika olarak güncellendi.',
                            ),
                          ),
                        );
                      }
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Atomic Settings card for JSON backup export and restore.
class SettingsBackupCard extends ConsumerWidget {
  const SettingsBackupCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isPro = ref.watch(subscriptionProvider.select((s) => s.isPro));

    return Card(
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.upload_file_outlined,
                color: theme.colorScheme.primary),
            title: Text('Kütüphane ve Notları Yedekle (JSON)',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: Text(
              'Kitap ilerlemelerinizi, notlarınızı ve seri geçmişinizi dışa aktarın',
              style: GoogleFonts.inter(fontSize: 12),
            ),
            trailing: Icon(
              isPro ? Icons.chevron_right_rounded : Icons.lock_outline_rounded,
            ),
            onTap: () => _exportBackup(context, ref, isPro),
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.restore_page_outlined,
                color: theme.colorScheme.primary),
            title: Text('Yedekten Geri Yükle',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: Text(
              'Daha önce aldığınız JSON yedeğini seçerek verilerinizi geri yükleyin',
              style: GoogleFonts.inter(fontSize: 12),
            ),
            trailing: Icon(
              isPro ? Icons.chevron_right_rounded : Icons.lock_outline_rounded,
            ),
            onTap: () => _importBackup(context, ref, isPro),
          ),
        ],
      ),
    );
  }

  Future<void> _exportBackup(BuildContext context, WidgetRef ref, bool isPro) async {
    if (!isPro) {
      TahrirProSheet.show(context);
      return;
    }
    final res = await ref
        .read(backupRestoreServiceProvider)
        .exportBackupJson(shareFile: true);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.isSuccess
                ? '✅ Yedek dosyası oluşturuldu: ${res.dataOrNull}'
                : 'Yedekleme hatası: ${res.errorOrNull?.message ?? ''}',
          ),
        ),
      );
    }
  }

  Future<void> _importBackup(BuildContext context, WidgetRef ref, bool isPro) async {
    if (!isPro) {
      TahrirProSheet.show(context);
      return;
    }
    final res = await ref.read(backupRestoreServiceProvider).importBackupJson();
    if (res.isSuccess) {
      final summary = res.dataOrNull;
      if (summary != null && summary.totalItems > 0) {
        await ref.read(bookshelfProvider.notifier).loadBooks();
        ref.read(highlightsRevisionProvider.notifier).state++;
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '✅ Geri yüklendi: ${summary.booksRestored} kitap, ${summary.highlightsRestored} not, ${summary.sessionsRestored} oturum.',
              ),
            ),
          );
        }
      }
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Geri yükleme hatası: ${res.errorOrNull?.message ?? ''}'),
        ),
      );
    }
  }
}

/// Atomic Settings card for dictionary lookup, Tahrir Pro, changelog, and version info.
class SettingsAboutCard extends ConsumerWidget {
  const SettingsAboutCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isPro = ref.watch(subscriptionProvider.select((s) => s.isPro));
    final subBadgeLabel =
        ref.watch(subscriptionProvider.select((s) => s.activeBadgeLabel));

    return Card(
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.menu_book_outlined,
                color: theme.colorScheme.primary),
            title: Text('Sözlük & Kavram Lügatı',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: Text('Akademik, edebi ve klasik Türkçe kavramlar sözlüğü',
                style: GoogleFonts.inter(fontSize: 12)),
            trailing: Icon(
              isPro ? Icons.chevron_right_rounded : Icons.lock_outline_rounded,
            ),
            onTap: () {
              if (!isPro) {
                TahrirProSheet.show(context);
                return;
              }
              DictionarySheet.show(context);
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.workspace_premium_outlined,
                color: theme.colorScheme.primary),
            title: Text('Tahrir Pro',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: Text('Durum: $subBadgeLabel',
                style: GoogleFonts.inter(fontSize: 12)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => TahrirProSheet.show(context),
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.history_edu_outlined,
                color: theme.colorScheme.primary),
            title: Text('Sürüm Notları & Yenilikler',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: Text('Son güncellemeler ve iyileştirmeler',
                style: GoogleFonts.inter(fontSize: 12)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => ChangelogModal.show(context),
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.verified_user_outlined,
                color: theme.colorScheme.primary),
            title: Text('Tahrir v${AppConstants.appVersion}',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: Text(
              'Tüm kitaplarınız ve notlarınız cihazınızda yerel olarak saklanır.',
              style: GoogleFonts.inter(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
