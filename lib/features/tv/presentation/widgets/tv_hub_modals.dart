import 'package:flutter/material.dart';

import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/widgets/tv_focusable.dart';

/// Seçilen Cüz için Mukabele veya Tam Ekran Mushaf başlatma diyalogunu açar.
void showTvHubJuzActionModal({
  required BuildContext context,
  required int juzNumber,
  required int startPage,
  required VoidCallback onStartMukabele,
  required Future<void> Function() onStartMushaf,
}) {
  showDialog<void>(
    context: context,
    builder: (ctx) => _TvHubJuzActionDialog(
      juzNumber: juzNumber,
      startPage: startPage,
      onClose: () => Navigator.of(ctx).pop(),
      onStartMukabele: () {
        Navigator.of(ctx).pop();
        onStartMukabele();
      },
      onStartMushaf: () async {
        Navigator.of(ctx).pop();
        await onStartMushaf();
      },
    ),
  );
}

/// 114 Sûre-i Celîle fihrist seçim penceresini açar.
void showTvHubSurahSelectorDialog({
  required BuildContext context,
  required void Function(int juzNumber, int startPage) onSelectSurah,
}) {
  showDialog<void>(
    context: context,
    builder: (ctx) => _TvHubSurahSelectorDialog(
      onClose: () => Navigator.of(ctx).pop(),
      onSelectSurah: (juzNumber, startPage) {
        Navigator.of(ctx).pop();
        onSelectSurah(juzNumber, startPage);
      },
    ),
  );
}

class _TvHubJuzActionDialog extends StatelessWidget {
  final int juzNumber;
  final int startPage;
  final VoidCallback onClose;
  final VoidCallback onStartMukabele;
  final Future<void> Function() onStartMushaf;

  const _TvHubJuzActionDialog({
    required this.juzNumber,
    required this.startPage,
    required this.onClose,
    required this.onStartMukabele,
    required this.onStartMushaf,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      backgroundColor: colors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(color: colors.accent.withValues(alpha: 0.45), width: 1.5),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: colors.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$juzNumber. CÜZ • SAYFA $startPage',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: colors.accent, letterSpacing: 0.5),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TvFocusable(
                    borderRadius: 12,
                    onPressed: onClose,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Text('✕ Kapat', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: colors.secondaryTextAlt)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text('$juzNumber. Cüzü Nasıl Açmak İstersiniz?', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: colors.primaryText)),
              const SizedBox(height: 6),
              Text(
                'Sesli kelime takipli mukabele dinleyebilir veya tam ekran Mushaf görünümünde okuyabilirsiniz.',
                style: TextStyle(fontSize: 13.5, color: colors.secondaryTextAlt),
              ),
              const SizedBox(height: 22),
              _TvHubJuzPrimaryMukabeleTile(colors: colors, isDark: isDark, onPressed: onStartMukabele),
              const SizedBox(height: 12),
              _TvHubJuzSecondaryMushafTile(colors: colors, onPressed: onStartMushaf),
            ],
          ),
        ),
      ),
    );
  }
}

class _TvHubJuzPrimaryMukabeleTile extends StatelessWidget {
  final AppThemeColors colors;
  final bool isDark;
  final VoidCallback onPressed;

  const _TvHubJuzPrimaryMukabeleTile({
    required this.colors,
    required this.isDark,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      autofocus: true,
      borderRadius: 18,
      onPressed: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? const [Color(0xFF2B231C), Color(0xFF1F1914)]
                : [colors.accent, Color.lerp(colors.accent, const Color(0xFF0E382C), 0.45)!],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFD4AF37).withValues(alpha: 0.65), width: 1.4),
        ),
        child: const Row(
          children: [
            Icon(Icons.play_circle_fill_rounded, color: Color(0xFFD4AF37), size: 28),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sesli & Kelime Takipli Mukabele Başlat', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFFFDF8EE))),
                  SizedBox(height: 2),
                  Text('Ok ile kelime takibi ve sesli tilâvet', style: TextStyle(fontSize: 12.5, color: Color(0xFFFFD56B))),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFFD4AF37), size: 16),
          ],
        ),
      ),
    );
  }
}

class _TvHubJuzSecondaryMushafTile extends StatelessWidget {
  final AppThemeColors colors;
  final Future<void> Function() onPressed;

  const _TvHubJuzSecondaryMushafTile({required this.colors, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      borderRadius: 18,
      onPressed: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: colors.pageBackground,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.accent.withValues(alpha: 0.45), width: 1.4),
        ),
        child: Row(
          children: [
            Icon(Icons.auto_stories_rounded, color: colors.accent, size: 26),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tam Ekran Kur’ân-ı Kerîm Oku (Mushaf & Meâl)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: colors.primaryText)),
                  const SizedBox(height: 2),
                  Text('TV ekranına özel büyük Mushaf hattı ve Türkçe meâl', style: TextStyle(fontSize: 12.5, color: colors.secondaryTextAlt)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: colors.accent, size: 16),
          ],
        ),
      ),
    );
  }
}

class _TvHubSurahSelectorDialog extends StatelessWidget {
  final VoidCallback onClose;
  final void Function(int juzNumber, int startPage) onSelectSurah;

  const _TvHubSurahSelectorDialog({required this.onClose, required this.onSelectSurah});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const surahs = SurahDataProvider.surahs;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final crossAxisCount = screenWidth < 520 ? 1 : (screenWidth < 760 ? 2 : (screenWidth < 1000 ? 3 : 4));
    final aspectRatio = screenWidth < 520 ? 4.2 : 2.8;
    final dialogInset = screenWidth < 600
        ? const EdgeInsets.symmetric(horizontal: 14, vertical: 18)
        : const EdgeInsets.symmetric(horizontal: 42, vertical: 28);

    return Dialog(
      backgroundColor: colors.cardBackground,
      insetPadding: dialogInset,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26), side: BorderSide(color: colors.borderStroke, width: 1.4)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.menu_book_rounded, color: colors.accent, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Sûre Fihristi (114 Sûre-i Celîle)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: screenWidth < 600 ? 17 : 20, fontWeight: FontWeight.w900, color: colors.primaryText),
                  ),
                ),
                const SizedBox(width: 8),
                TvFocusable(
                  borderRadius: 12,
                  onPressed: onClose,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  child: Text('✕ Kapat', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: colors.secondaryTextAlt)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: GridView.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: aspectRatio,
                ),
                itemCount: surahs.length,
                itemBuilder: (context, index) {
                  final surah = surahs[index];
                  return _TvHubSurahGridTile(
                    surah: surah,
                    autofocus: index == 0,
                    colors: colors,
                    onTap: () => onSelectSurah(surah.juzNumber, surah.startPage),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TvHubSurahGridTile extends StatelessWidget {
  final SureItem surah;
  final bool autofocus;
  final AppThemeColors colors;
  final VoidCallback onTap;

  const _TvHubSurahGridTile({
    required this.surah,
    required this.autofocus,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      autofocus: autofocus,
      borderRadius: 16,
      onPressed: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: colors.pageBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.borderStroke),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: colors.accent.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
              child: Text('${surah.id}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: colors.accent)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(surah.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: colors.primaryText)),
                  Text('Sayfa ${surah.startPage} • ${surah.ayetSayisi} Âyet', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: colors.secondaryTextAlt)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
