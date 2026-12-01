import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/widgets/tv_focusable.dart';
import '../../../kuran/providers/kuran_providers.dart';
import 'tv_hub_hero_cards.dart';

/// 1 – 30. Cüz yatay odaklanabilir hızlı seçim şeridi.
class TvHubJuzStrip extends StatelessWidget {
  final AppThemeColors colors;
  final bool isDark;
  final MukabeleSyncState mukabeleSync;
  final bool isCompactWidth;
  final bool isPortraitCompact;
  final bool isCompactHeight;
  final void Function(int juzNumber, int startPage) onSelectJuz;

  const TvHubJuzStrip({
    super.key,
    required this.colors,
    required this.isDark,
    required this.mukabeleSync,
    required this.isCompactWidth,
    required this.isPortraitCompact,
    required this.isCompactHeight,
    required this.onSelectJuz,
  });

  static const List<int> _juzStartPages = <int>[
    1, 22, 42, 62, 82, 102, 122, 142, 162, 182,
    202, 222, 242, 262, 282, 302, 322, 342, 362, 382,
    402, 422, 442, 462, 482, 502, 522, 542, 562, 582,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        isCompactWidth ? 14 : 20,
        isCompactHeight ? 10 : 14,
        isCompactWidth ? 14 : 20,
        isCompactHeight ? 10 : 14,
      ),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.borderStroke, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.auto_stories_rounded, size: 18, color: colors.accent),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Hızlı Cüz Seçimi (1 – 30. Cüz)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isCompactWidth ? 14.5 : 16,
                    fontWeight: FontWeight.w900,
                    color: colors.primaryText,
                  ),
                ),
              ),
              if (!isPortraitCompact) ...[
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    '◀ / ▶ Kumanda ile Cüz Seçin • OK ile Mukabele veya Mushaf Açın',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: colors.secondaryTextAlt,
                    ),
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: isCompactHeight ? 8 : 10),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 30,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final juzNo = index + 1;
                final startPage = _juzStartPages[index];
                return _TvHubJuzTile(
                  juzNo: juzNo,
                  startPage: startPage,
                  isCurrentJuz: mukabeleSync.lastJuz == juzNo,
                  colors: colors,
                  isCompactWidth: isCompactWidth,
                  isCompactHeight: isCompactHeight,
                  onTap: () => onSelectJuz(juzNo, startPage),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TvHubJuzTile extends StatelessWidget {
  final int juzNo;
  final int startPage;
  final bool isCurrentJuz;
  final AppThemeColors colors;
  final bool isCompactWidth;
  final bool isCompactHeight;
  final VoidCallback onTap;

  const _TvHubJuzTile({
    required this.juzNo,
    required this.startPage,
    required this.isCurrentJuz,
    required this.colors,
    required this.isCompactWidth,
    required this.isCompactHeight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      borderRadius: 16,
      onPressed: onTap,
      child: Container(
        width: isCompactWidth ? 114 : 130,
        padding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: isCompactHeight ? 6 : 8,
        ),
        decoration: BoxDecoration(
          color: isCurrentJuz ? colors.accent : colors.pageBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isCurrentJuz ? const Color(0xFFD4AF37) : colors.borderStroke,
            width: isCurrentJuz ? 1.8 : 1.1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$juzNo. Cüz',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isCompactHeight ? 14.5 : 16,
                fontWeight: FontWeight.w900,
                color: isCurrentJuz ? Colors.white : colors.primaryText,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              isCurrentJuz ? 'Kaldığınız Cüz' : 'Sayfa $startPage',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isCurrentJuz
                    ? const Color(0xFFFFD56B)
                    : colors.secondaryTextAlt,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Zikirce TV ana ekranı Mukabele + Mushaf hero kartları ve Cüz şeridi duyarlı gövdesi.
class TvHubBodyLayout extends ConsumerWidget {
  final AppThemeColors colors;
  final bool isDark;
  final double maxWidth;
  final double maxHeight;
  final bool isCompactWidth;
  final bool isPortraitCompact;
  final bool isCompactHeight;
  final bool useScrollableBody;
  final FocusNode mukabeleHeroFocusNode;
  final FocusNode mushafHeroFocusNode;
  final void Function(int lastPage) onOpenMukabele;
  final void Function(int effectiveMushafPage) onOpenMushaf;
  final void Function(int juzNumber, int startPage) onSelectJuz;

  const TvHubBodyLayout({
    super.key,
    required this.colors,
    required this.isDark,
    required this.maxWidth,
    required this.maxHeight,
    required this.isCompactWidth,
    required this.isPortraitCompact,
    required this.isCompactHeight,
    required this.useScrollableBody,
    required this.mukabeleHeroFocusNode,
    required this.mushafHeroFocusNode,
    required this.onOpenMukabele,
    required this.onOpenMushaf,
    required this.onSelectJuz,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mukabeleSync = ref.watch(mukabeleSyncProvider);
    final effectiveMushafPage = ref.watch(currentMushafPageProvider).clamp(1, 605);
    final mushafJuz = (((effectiveMushafPage - 1) ~/ 20) + 1).clamp(1, 30);
    final mushafProgressPercent =
        ((effectiveMushafPage / 605.0) * 100).round().clamp(1, 100);
    final mukabeleProgressPercent =
        ((mukabeleSync.lastPage / 605.0) * 100).round().clamp(1, 100);
    final isCompactTvHeight = maxHeight < 620;
    final showMiniIllustration = maxWidth >= 1000 && !isCompactHeight;

    final mukabeleCard = TvHubMukabeleHeroCard(
      focusNode: mukabeleHeroFocusNode,
      colors: colors,
      isDark: isDark,
      mukabeleSync: mukabeleSync,
      progressPercent: mukabeleProgressPercent,
      useScrollableBody: useScrollableBody,
      isCompactWidth: isCompactWidth,
      isCompactTvHeight: isCompactTvHeight,
      onPressed: () => onOpenMukabele(mukabeleSync.lastPage),
    );
    final mushafCard = TvHubMushafHeroCard(
      focusNode: mushafHeroFocusNode,
      colors: colors,
      isDark: isDark,
      effectiveMushafPage: effectiveMushafPage,
      mushafJuz: mushafJuz,
      progressPercent: mushafProgressPercent,
      useScrollableBody: useScrollableBody,
      isCompactWidth: isCompactWidth,
      isCompactTvHeight: isCompactTvHeight,
      showMiniIllustration: showMiniIllustration,
      onPressed: () => onOpenMushaf(effectiveMushafPage),
    );
    final juzStrip = TvHubJuzStrip(
      colors: colors,
      isDark: isDark,
      mukabeleSync: mukabeleSync,
      isCompactWidth: isCompactWidth,
      isPortraitCompact: isPortraitCompact,
      isCompactHeight: isCompactHeight,
      onSelectJuz: onSelectJuz,
    );

    if (useScrollableBody) {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isPortraitCompact) ...[
              mukabeleCard,
              const SizedBox(height: 12),
              mushafCard,
            ] else
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: mukabeleCard),
                    const SizedBox(width: 14),
                    Expanded(child: mushafCard),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            SizedBox(height: isPortraitCompact ? 132 : 122, child: juzStrip),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 64,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: mukabeleCard),
              const SizedBox(width: 20),
              Expanded(child: mushafCard),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(flex: 36, child: juzStrip),
      ],
    );
  }
}
