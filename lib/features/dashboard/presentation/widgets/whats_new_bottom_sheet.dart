import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/changelog_service.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import 'whats_new_changelog_card.dart';

class WhatsNewBottomSheet extends StatefulWidget {
  final bool isHistoryMode;

  const WhatsNewBottomSheet({
    super.key,
    this.isHistoryMode = false,
  });

  /// Güncelleme sonrası otomatik açılan tek sürüm çekmecesi
  static Future<void> show(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const WhatsNewBottomSheet(isHistoryMode: false),
    );
    // Kapatıldığında görüldü olarak işaretle
    await ChangelogService.markCurrentVersionAsSeen();
  }

  /// Ayarlar ekranından açılan geçmiş ve tüm sürümleri inceleme çekmecesi
  static Future<void> showHistory(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const WhatsNewBottomSheet(isHistoryMode: true),
    );
  }

  @override
  State<WhatsNewBottomSheet> createState() => _WhatsNewBottomSheetState();
}

class _WhatsNewBottomSheetState extends State<WhatsNewBottomSheet> {
  late bool _showHistory;
  int _selectedHistoryIndex = 0;

  @override
  void initState() {
    super.initState();
    _showHistory = widget.isHistoryMode;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    const allReleases = ChangelogService.releases;
    final currentRelease = _showHistory 
        ? allReleases[_selectedHistoryIndex.clamp(0, allReleases.length - 1)]
        : ChangelogService.latestRelease;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Sürükleme Çubuğu (Drag Handle)
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8),
              child: Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: colors.secondaryTextAlt.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),

            // Üst Başlık ve Rozet Bölümü
            _WhatsNewHeaderSection(
              colors: colors,
              l10n: l10n,
              lang: lang,
              isDark: isDark,
              showHistory: _showHistory,
              selectedHistoryIndex: _selectedHistoryIndex,
              allReleases: allReleases,
              currentRelease: currentRelease,
              onSelectRelease: (idx) => setState(() => _selectedHistoryIndex = idx),
            ),

            Divider(height: 1, thickness: 1, color: colors.borderStroke.withValues(alpha: 0.4)),

            // Yenilik Maddeleri Listesi (Scrollable)
            Flexible(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                itemCount: currentRelease.items.length,
                itemBuilder: (context, index) {
                  return WhatsNewChangelogCard(
                    colors: colors,
                    l10n: l10n,
                    lang: lang,
                    item: currentRelease.items[index],
                    isDark: isDark,
                  );
                },
              ),
            ),

            Divider(height: 1, thickness: 1, color: colors.borderStroke.withValues(alpha: 0.4)),

            // Alt Butonlar Bölümü
            _WhatsNewFooterButtons(
              colors: colors,
              l10n: l10n,
              showHistory: _showHistory,
              hasMultipleReleases: allReleases.length > 1,
              onShowHistory: () => setState(() => _showHistory = true),
            ),
          ],
        ),
      ),
    );
  }
}

class _WhatsNewHeaderSection extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final String lang;
  final bool isDark;
  final bool showHistory;
  final int selectedHistoryIndex;
  final List<ChangelogRelease> allReleases;
  final ChangelogRelease currentRelease;
  final ValueChanged<int> onSelectRelease;

  const _WhatsNewHeaderSection({
    required this.colors,
    required this.l10n,
    required this.lang,
    required this.isDark,
    required this.showHistory,
    required this.selectedHistoryIndex,
    required this.allReleases,
    required this.currentRelease,
    required this.onSelectRelease,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _WhatsNewRocketBadge(colors: colors),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      showHistory
                          ? l10n.translate('Changelog_AllReleasesTitle')
                          : l10n.translate('Changelog_WhatsNewTitle'),
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: colors.primaryText,
                        letterSpacing: -0.3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: colors.accent.withValues(alpha: isDark ? 0.2 : 0.12),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: colors.accent.withValues(alpha: 0.3),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            'v${currentRelease.versionName} (${currentRelease.versionCode})',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: colors.accent,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '• ${currentRelease.getReleaseDate(lang)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: colors.secondaryTextAlt,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  HapticService.selectionClick();
                  Navigator.of(context).pop();
                },
                icon: Icon(Icons.close_rounded, color: colors.secondaryTextAlt),
                splashRadius: 22,
              ),
            ],
          ),
          if (showHistory && allReleases.length > 1) ...[
            const SizedBox(height: 14),
            _WhatsNewReleaseSelector(
              colors: colors,
              allReleases: allReleases,
              selectedHistoryIndex: selectedHistoryIndex,
              onSelectRelease: onSelectRelease,
            ),
          ],
        ],
      ),
    );
  }
}

class _WhatsNewRocketBadge extends StatelessWidget {
  final AppThemeColors colors;

  const _WhatsNewRocketBadge({required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors.accent, colors.accentLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colors.accent.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 26),
    );
  }
}

class _WhatsNewReleaseSelector extends StatelessWidget {
  final AppThemeColors colors;
  final List<ChangelogRelease> allReleases;
  final int selectedHistoryIndex;
  final ValueChanged<int> onSelectRelease;

  const _WhatsNewReleaseSelector({
    required this.colors,
    required this.allReleases,
    required this.selectedHistoryIndex,
    required this.onSelectRelease,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: allReleases.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final rel = allReleases[index];
          final isSelected = index == selectedHistoryIndex;
          return GestureDetector(
            onTap: () {
              HapticService.selectionClick();
              onSelectRelease(index);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? colors.accent
                    : colors.cardBackgroundAlt.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? colors.accent
                      : colors.borderStroke.withValues(alpha: 0.4),
                ),
              ),
              child: Center(
                child: Text(
                  'v${rel.versionName}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.white : colors.primaryText,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WhatsNewFooterButtons extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final bool showHistory;
  final bool hasMultipleReleases;
  final VoidCallback onShowHistory;

  const _WhatsNewFooterButtons({
    required this.colors,
    required this.l10n,
    required this.showHistory,
    required this.hasMultipleReleases,
    required this.onShowHistory,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                HapticService.selectionClick();
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: Colors.white,
                elevation: 0,
                shadowColor: colors.accent.withValues(alpha: 0.4),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(
                showHistory
                    ? l10n.translate('Changelog_ActionClose')
                    : l10n.translate('Changelog_ActionDismiss'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
          if (!showHistory && hasMultipleReleases) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: () {
                HapticService.selectionClick();
                onShowHistory();
              },
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: colors.secondaryText,
              ),
              child: Text(
                l10n.translate('Changelog_AllHistoryBtn'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.secondaryText,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
