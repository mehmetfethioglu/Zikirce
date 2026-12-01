import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/tafseer_service.dart';
import 'tafseer_bottom_sheet.dart';

/// Tefsir Okuma Modunda üstteki Tefsir Kaynağı seçici çubuğu.
class MushafTafseerControlToolbar extends ConsumerWidget {
  final Set<String> downloadedTafseerIds;
  final bool isDark;
  final Color tezhipGold;
  final Color headerFooterTextColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onReloadTafseer;

  const MushafTafseerControlToolbar({
    super.key,
    required this.downloadedTafseerIds,
    required this.isDark,
    required this.tezhipGold,
    required this.headerFooterTextColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onReloadTafseer,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeTafseerId = ref.watch(activeTafseerSourceProvider);
    final barBg = isDark ? const Color(0xFF161A20) : const Color(0xFFF4EDE0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: barBg,
        border: Border(
          bottom: BorderSide(color: tezhipGold.withValues(alpha: 0.35), width: 1.0),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final src in TafseerService.availableSources)
              _TafseerSourceChip(
                source: src,
                isSelected: src.id == activeTafseerId,
                isDownloaded: downloadedTafseerIds.contains(src.id),
                isDark: isDark,
                tezhipGold: tezhipGold,
                headerFooterTextColor: headerFooterTextColor,
                primaryTextColor: primaryTextColor,
                secondaryTextColor: secondaryTextColor,
                onTap: () async {
                  HapticFeedback.selectionClick();
                  await ref.read(activeTafseerSourceProvider.notifier).setSource(src.id);
                  onReloadTafseer();
                },
              ),
            _TafseerManageChip(
              tezhipGold: tezhipGold,
              headerFooterTextColor: headerFooterTextColor,
              secondaryTextColor: secondaryTextColor,
              onTap: () async {
                await TafseerLibraryManagerSheet.show(context);
                onReloadTafseer();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TafseerSourceChip extends StatelessWidget {
  final TafseerSourceInfo source;
  final bool isSelected;
  final bool isDownloaded;
  final bool isDark;
  final Color tezhipGold;
  final Color headerFooterTextColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onTap;

  const _TafseerSourceChip({
    required this.source,
    required this.isSelected,
    required this.isDownloaded,
    required this.isDark,
    required this.tezhipGold,
    required this.headerFooterTextColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? headerFooterTextColor
                : (isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : Colors.white.withValues(alpha: 0.7)),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
                  ? headerFooterTextColor
                  : tezhipGold.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDownloaded
                    ? Icons.check_circle_rounded
                    : Icons.cloud_download_outlined,
                size: 13.5,
                color: isSelected
                    ? Colors.white
                    : (isDownloaded ? headerFooterTextColor : secondaryTextColor),
              ),
              const SizedBox(width: 5),
              Text(
                source.shortTitle,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : primaryTextColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TafseerManageChip extends StatelessWidget {
  final Color tezhipGold;
  final Color headerFooterTextColor;
  final Color secondaryTextColor;
  final VoidCallback onTap;

  const _TafseerManageChip({
    required this.tezhipGold,
    required this.headerFooterTextColor,
    required this.secondaryTextColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: tezhipGold.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.tune_rounded, size: 14, color: headerFooterTextColor),
            const SizedBox(width: 4),
            Text(
              'Yönet',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: secondaryTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
