import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

Future<bool?> showMushafHatimExitDialog({
  required BuildContext context,
  required bool isLastPage,
  required int currentPage,
  required String hatimTitle,
}) {
  return showDialog<bool?>(
    context: context,
    builder: (ctx) => _MushafHatimExitDialog(
      isLastPage: isLastPage,
      currentPage: currentPage,
      hatimTitle: hatimTitle,
    ),
  );
}

Future<bool?> showMushafSurahBadgePromptDialog({
  required BuildContext context,
  required String surahName,
}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => _MushafSurahBadgePromptDialog(surahName: surahName),
  );
}

Future<void> showMushafJumpToPageDialog({
  required BuildContext context,
  required bool isDark,
  required ValueChanged<int> onJumpToPage,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => MushafJumpToPageDialog(
      isDark: isDark,
      onJumpToPage: onJumpToPage,
    ),
  );
}

class _MushafHatimExitDialog extends StatelessWidget {
  final bool isLastPage;
  final int currentPage;
  final String hatimTitle;

  const _MushafHatimExitDialog({
    required this.isLastPage,
    required this.currentPage,
    required this.hatimTitle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF23262F) : Colors.white;
    final textColor =
        isDark ? const Color(0xFFE8DDD0) : const Color(0xFF1E2B27);
    final subColor =
        isDark ? const Color(0xFFA89888) : const Color(0xFF506861);

    return AlertDialog(
      backgroundColor: cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          Text(isLastPage ? '🎉 ' : '🕌 ', style: const TextStyle(fontSize: 22)),
          Expanded(
            child: Text(
              isLastPage ? 'Hatim Tamamlandı mı?' : 'Hatim İlerlemesi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
      content: Text(
        isLastPage
            ? '$currentPage. sayfadasınız. "$hatimTitle" hatminizi tamamladınız mı?'
            : 'Kaldığınız yer ($currentPage. Sayfa) "$hatimTitle" hatminize kaydedilsin mi?',
        style: TextStyle(fontSize: 14.5, color: subColor, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(
            'Kaydetme',
            style: TextStyle(
              color: isDark ? Colors.white60 : Colors.black54,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (isLastPage)
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              '$currentPage\'te Kaldım',
              style: const TextStyle(
                color: Color(0xFF2D7D76),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2D7D76),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: isLastPage ? 16 : 18,
              vertical: 10,
            ),
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            isLastPage ? 'Evet, Bitir' : 'Kaydet',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

class _MushafSurahBadgePromptDialog extends StatelessWidget {
  final String surahName;

  const _MushafSurahBadgePromptDialog({required this.surahName});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E2129) : Colors.white;
    final textColor =
        isDark ? const Color(0xFFE8DDD0) : const Color(0xFF1E2B27);
    final subColor =
        isDark ? const Color(0xFFA89888) : const Color(0xFF506861);

    return AlertDialog(
      backgroundColor: cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          const Text('🎉 ', style: TextStyle(fontSize: 22)),
          Expanded(
            child: Text(
              '$surahName Sûresi Tamamlandı',
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
      content: Text(
        'Mâşâallâh! Bu sure için rozet kartı oluşturup okumalarınızı takip etmek ister misiniz?',
        style: TextStyle(fontSize: 13.5, color: subColor, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            'Şimdilik Değil',
            style: TextStyle(color: subColor, fontWeight: FontWeight.w600),
          ),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2D7D76),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text(
            'Rozet Oluştur',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

class MushafJumpToPageDialog extends StatefulWidget {
  final bool isDark;
  final ValueChanged<int> onJumpToPage;

  const MushafJumpToPageDialog({
    super.key,
    required this.isDark,
    required this.onJumpToPage,
  });

  @override
  State<MushafJumpToPageDialog> createState() => _MushafJumpToPageDialogState();
}

class _MushafJumpToPageDialogState extends State<MushafJumpToPageDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final cardBg = isDark ? AppColors.darkCard : const Color(0xFFFFFDF8);
    final textColor = isDark ? Colors.white : const Color(0xFF1E2B27);
    final borderColor = isDark ? AppColors.darkBorder : const Color(0xFFE2DDD2);

    return AlertDialog(
      backgroundColor: cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Sayfaya Git (1 - 605)',
        style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
      ),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        autofocus: true,
        style: TextStyle(color: textColor),
        decoration: InputDecoration(
          hintText: 'Sayfa Numarası (1-605)',
          hintStyle: const TextStyle(color: Color(0xFF8A9BAE)),
          filled: true,
          fillColor: isDark ? AppColors.darkBackground : const Color(0xFFF4EFE6),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: borderColor),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'İptal',
            style: TextStyle(
              color: isDark ? Colors.white60 : const Color(0xFF6B7280),
            ),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: isDark ? AppColors.gold500 : AppColors.emerald700,
            foregroundColor: isDark ? Colors.black : Colors.white,
          ),
          onPressed: () {
            final page = int.tryParse(_controller.text.trim());
            if (page != null && page >= 1 && page <= 605) {
              widget.onJumpToPage(page);
              Navigator.of(context).pop();
            }
          },
          child: const Text('Git', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
