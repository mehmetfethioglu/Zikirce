import 'package:flutter/material.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';

/// Header section for DynamicSurahDetailBottomSheet.
class SurahDetailHeader extends StatelessWidget {
  final DynamicSurahInfo info;
  final String? arabicName;
  final Color coralBg;
  final Color primaryTextColor;

  const SurahDetailHeader({
    super.key,
    required this.info,
    required this.arabicName,
    required this.coralBg,
    required this.primaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: coralBg.withValues(alpha: 0.18),
                border: Border.all(color: coralBg.withValues(alpha: 0.4), width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(info.icon, style: const TextStyle(fontSize: 26)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: coralBg.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      info.subtitle,
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: coralBg),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        info.title,
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryTextColor),
                      ),
                      if (arabicName != null) ...[
                        const SizedBox(width: 8),
                        QuranStyleArabicText(
                          text: arabicName!,
                          fontSize: 20,
                          height: 1.5,
                          color: coralBg,
                          boldOverride: true,
                          highlightDivineOverride: false,
                          textAlign: TextAlign.right,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Surah specs (place of revelation, verse count, juz, page range).
class SurahSpecCard extends StatelessWidget {
  final String surahType;
  final int ayetCount;
  final int juzNo;
  final int startPage;
  final int endPage;
  final Color surfaceBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;

  const SurahSpecCard({
    super.key,
    required this.surahType,
    required this.ayetCount,
    required this.juzNo,
    required this.startPage,
    required this.endPage,
    required this.surfaceBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderStroke),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _SurahSpecItem(
                  title: 'Nüzûl Mekânı',
                  value: surahType,
                  icon: Icons.location_on_outlined,
                  textColor: primaryTextColor,
                  subColor: secondaryTextColor,
                ),
              ),
              Expanded(
                child: _SurahSpecItem(
                  title: 'Ayet Sayısı',
                  value: '$ayetCount Ayet',
                  icon: Icons.format_list_numbered_rounded,
                  textColor: primaryTextColor,
                  subColor: secondaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _SurahSpecItem(
                  title: 'Cüz Bilgisi',
                  value: '$juzNo. Cüz',
                  icon: Icons.menu_book_rounded,
                  textColor: primaryTextColor,
                  subColor: secondaryTextColor,
                ),
              ),
              Expanded(
                child: _SurahSpecItem(
                  title: 'Sayfa Aralığı',
                  value: '$startPage. - $endPage. Sayfa',
                  icon: Icons.chrome_reader_mode_outlined,
                  textColor: primaryTextColor,
                  subColor: secondaryTextColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SurahSpecItem extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color textColor;
  final Color subColor;

  const _SurahSpecItem({
    required this.title,
    required this.value,
    required this.icon,
    required this.textColor,
    required this.subColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: subColor),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 10, color: subColor)),
            Text(
              value,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textColor),
            ),
          ],
        ),
      ],
    );
  }
}

/// Surah spiritual virtue card.
class SurahVirtueCard extends StatelessWidget {
  final String virtue;
  final Color coralBg;
  final Color primaryTextColor;

  const SurahVirtueCard({
    super.key,
    required this.virtue,
    required this.coralBg,
    required this.primaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: coralBg.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: coralBg.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('✨', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Text(
                'Sûrenin Fazileti ve Hikmeti',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: coralBg),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            virtue,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: primaryTextColor,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

/// Listen / Read bottom CTA row.
class SurahActionButtons extends StatelessWidget {
  final Color coralBg;
  final VoidCallback onListen;
  final VoidCallback onRead;

  const SurahActionButtons({
    super.key,
    required this.coralBg,
    required this.onListen,
    required this.onRead,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: coralBg,
              side: BorderSide(color: coralBg),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: () {
              Navigator.of(context).pop();
              onListen();
            },
            icon: const Icon(Icons.headphones_rounded, size: 18),
            label: const Text('Dinle', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: coralBg,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 3,
            ),
            onPressed: () {
              Navigator.of(context).pop();
              onRead();
            },
            icon: const Icon(Icons.auto_stories_rounded, size: 18),
            label: const Text('Sûreyi Oku', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }
}
