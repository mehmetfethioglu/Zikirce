import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../hatim/presentation/widgets/hatim_duasi_modal.dart';
import '../../../hatim/providers/hatim_providers.dart';
import 'kuran_juz_picker_sheet.dart';

typedef MukabeleOpenCallback = void Function({
  Hatim? activeHatim,
  int initialPage,
  int? initialJuz,
});

void showStartMukabeleDialog({
  required BuildContext context,
  required WidgetRef ref,
  required MukabeleOpenCallback onOpenMukabele,
}) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _StartMukabeleSheetBody(
      hostContext: context,
      sheetContext: ctx,
      ref: ref,
      onOpenMukabele: onOpenMukabele,
    ),
  );
}

class _StartMukabeleSheetBody extends StatelessWidget {
  final BuildContext hostContext;
  final BuildContext sheetContext;
  final WidgetRef ref;
  final MukabeleOpenCallback onOpenMukabele;

  const _StartMukabeleSheetBody({
    required this.hostContext,
    required this.sheetContext,
    required this.ref,
    required this.onOpenMukabele,
  });

  Future<void> _createAndOpen({
    required String title,
    required int startPage,
    int? initialJuz,
    DateTime? targetDate,
  }) async {
    final hatimId = await ref.read(hatimNotifierProvider).createMukabeleHatim(
          title: title,
          startPage: startPage,
          targetDate: targetDate,
        );
    final db = ref.read(databaseProvider);
    final hatim = await (db.select(db.hatims)..where((t) => t.id.equals(hatimId)))
        .getSingleOrNull();
    onOpenMukabele(
      activeHatim: hatim,
      initialPage: startPage,
      initialJuz: initialJuz,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1C2026) : Colors.white;
    final titleColor = isDark ? Colors.white : const Color(0xFF1E2B27);
    final subColor = isDark ? const Color(0xFF8A9BAE) : const Color(0xFF6B7280);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Text('🕌 ', style: TextStyle(fontSize: 22)),
              Expanded(
                child: Text(
                  context.l10n.mukabeleStartNewPrompt,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: titleColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Kelime kelime senkron takip ve kesintisiz tilavet ile hatim yapın.',
            style: TextStyle(fontSize: 13, color: subColor),
          ),
          const SizedBox(height: 20),
          _MukabeleOptionsList(
            hostContext: hostContext,
            sheetContext: sheetContext,
            isDark: isDark,
            onCreateAndOpen: _createAndOpen,
          ),
        ],
      ),
    );
  }
}

class _MukabeleOptionsList extends StatelessWidget {
  final BuildContext hostContext;
  final BuildContext sheetContext;
  final bool isDark;
  final Future<void> Function({
    required String title,
    required int startPage,
    int? initialJuz,
    DateTime? targetDate,
  }) onCreateAndOpen;

  const _MukabeleOptionsList({
    required this.hostContext,
    required this.sheetContext,
    required this.isDark,
    required this.onCreateAndOpen,
  });

  @override
  Widget build(BuildContext context) {
    final gold = isDark ? AppColors.gold400 : const Color(0xFFB57D15);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MukabeleOptionTile(
          iconEmoji: '🌙',
          title: context.l10n.mukabeleTypeRamadan30Days,
          subtitle: context.l10n.mukabeleDescRamadan,
          badge: '30 Gün',
          accentColor: const Color(0xFF10B981),
          isDark: isDark,
          onTap: () async {
            Navigator.of(sheetContext).pop();
            await onCreateAndOpen(
              title: '30 Günlük Ramazan Mukabelesi',
              startPage: 1,
              targetDate: DateTime.now().add(const Duration(days: 30)),
            );
          },
        ),
        const SizedBox(height: 12),
        MukabeleOptionTile(
          iconEmoji: '📖',
          title: context.l10n.mukabeleTypePersonalFull,
          subtitle: context.l10n.mukabeleDescPersonal,
          badge: '1-604 Sayfa',
          accentColor: gold,
          isDark: isDark,
          onTap: () async {
            Navigator.of(sheetContext).pop();
            await onCreateAndOpen(
              title: 'Bireysel Mukabele Hatmi',
              startPage: 1,
            );
          },
        ),
        const SizedBox(height: 12),
        MukabeleOptionTile(
          iconEmoji: '🎯',
          title: context.l10n.mukabeleTypeCustomJuz,
          subtitle: context.l10n.mukabeleDescCustom,
          badge: 'Cüz Seç',
          accentColor: const Color(0xFF3B82F6),
          isDark: isDark,
          onTap: () async {
            Navigator.of(sheetContext).pop();
            final selectedJuz = await pickJuzNumberDialog(hostContext);
            if (selectedJuz != null) {
              await onCreateAndOpen(
                title: '$selectedJuz. Cüz Mukabelesi',
                startPage: SurahDataProvider.getJuzStartPage(selectedJuz),
                initialJuz: selectedJuz,
              );
            }
          },
        ),
        const SizedBox(height: 12),
        MukabeleOptionTile(
          iconEmoji: '🤲',
          title: 'Sadece Hatim Duası Oku',
          subtitle: 'Matbû Kur’ân sonundaki hatim ve bağışlama duası',
          badge: 'Harici Hatim',
          accentColor: const Color(0xFFD97706),
          isDark: isDark,
          onTap: () {
            Navigator.of(sheetContext).pop();
            HatimDuasiModal.show(hostContext);
          },
        ),
      ],
    );
  }
}

class MukabeleOptionTile extends StatelessWidget {
  final String iconEmoji;
  final String title;
  final String subtitle;
  final String badge;
  final Color accentColor;
  final bool isDark;
  final VoidCallback onTap;

  const MukabeleOptionTile({
    super.key,
    required this.iconEmoji,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.accentColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF242932) : const Color(0xFFF6F8F7),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark ? const Color(0xFF353C48) : const Color(0xFFE2DDD2),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(iconEmoji, style: const TextStyle(fontSize: 22)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF1E2B27),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: accentColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark
                          ? const Color(0xFF8A9BAE)
                          : const Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: accentColor),
          ],
        ),
      ),
    );
  }
}
