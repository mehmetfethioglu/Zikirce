import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/models/badge_models.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../../gamification/services/custom_badge_service.dart';
import '../../../kuran/presentation/screens/mushaf_screen.dart';
import '../../../kuran/presentation/widgets/add_custom_quran_badge_sheet.dart';

void openCustomBadgeInMushaf(BuildContext context, CustomQuranBadge badge) {
  var targetPage = 1;
  SureItem? targetSurah;

  if (badge.scope == 'Surah') {
    final surahId = int.tryParse(badge.scopeValue);
    if (surahId != null) {
      targetSurah = SurahDataProvider.getSurahById(surahId);
      if (targetSurah != null) targetPage = targetSurah.startPage;
    }
  } else if (badge.scope == 'Juz') {
    final juzNo = int.tryParse(badge.scopeValue);
    if (juzNo != null && juzNo >= 1 && juzNo <= 30) {
      targetPage = juzNo == 1 ? 1 : ((juzNo - 1) * 20) + 2;
    }
  } else if (badge.scope == 'Page') {
    final pageNo = int.tryParse(badge.scopeValue);
    if (pageNo != null && pageNo >= 1 && pageNo <= 604) {
      targetPage = pageNo;
    }
  }

  Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute(
      builder: (_) => MushafScreen(
        initialPage: targetPage,
        targetSurah: targetSurah,
        streakKey: 'CustomBadge_${badge.id}',
      ),
    ),
  );
}

Future<void> showCustomQuranBadgeDialog({
  required BuildContext context,
  required WidgetRef ref,
  required CustomQuranBadge badge,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => _CustomQuranBadgeDialog(
      badge: badge,
      onEdit: () {
        Navigator.of(ctx).pop();
        AddCustomQuranBadgeSheet.show(
          context,
          badgeToEdit: badge,
          onBadgeCreated: () =>
              ref.read(badgeRefreshTriggerProvider.notifier).state++,
        );
      },
      onDelete: () async {
        Navigator.of(ctx).pop();
        await CustomBadgeService.deleteCustomBadge(badge.id);
        ref.read(badgeRefreshTriggerProvider.notifier).state++;
      },
      onRead: () {
        Navigator.of(ctx).pop();
        openCustomBadgeInMushaf(context, badge);
      },
    ),
  );
}

class _CustomQuranBadgeDialog extends StatelessWidget {
  final CustomQuranBadge badge;
  final VoidCallback onEdit;
  final Future<void> Function() onDelete;
  final VoidCallback onRead;

  const _CustomQuranBadgeDialog({
    required this.badge,
    required this.onEdit,
    required this.onDelete,
    required this.onRead,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final status =
        badge.isUnlocked ? '✓ Kazanıldı' : 'İlerleme: ${badge.progressText}';

    return AlertDialog(
      backgroundColor: colors.cardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Text(badge.iconEmoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              badge.title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colors.primaryText,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kapsam: ${badge.scopeDisplayName}',
            style: TextStyle(fontSize: 13, color: colors.primaryText),
          ),
          const SizedBox(height: 4),
          Text(
            'Hedef: ${badge.targetDays <= 0 ? 'Sonsuz Vird (Sürekli)' : '${badge.targetDays} Okuma'}',
            style: TextStyle(fontSize: 13, color: colors.primaryText),
          ),
          if (badge.dailyTarget > 1) ...[
            const SizedBox(height: 4),
            Text(
              'Günlük Hedef: ${badge.dailyTarget} Okuma',
              style: TextStyle(fontSize: 13, color: colors.primaryText),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            status,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: badge.glowColor,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: onEdit,
          child: Text(
            'Hedefi Düzenle',
            style: TextStyle(
              color: badge.glowColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        TextButton(
          onPressed: onDelete,
          child: const Text(
            'Sil',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
          ),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: badge.glowColor,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          icon: const Icon(Icons.menu_book_rounded, size: 16),
          label: Text(
            badge.totalReadCount > 0 || badge.currentStreak > 0
                ? 'Okumaya Devam Et'
                : 'Okumaya Başla',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          onPressed: onRead,
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Kapat'),
        ),
      ],
    );
  }
}
