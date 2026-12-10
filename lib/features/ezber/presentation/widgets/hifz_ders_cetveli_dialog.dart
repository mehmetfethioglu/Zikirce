import 'package:flutter/material.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../domain/hifz_fsrs_models.dart';

/// Interactive 604-page Mushaf memorization grid covering all 30 juz plus pages 601-604.
class HifzDersCetveliDialog extends StatefulWidget {
  final Map<int, HifzPageStatus> statusesByPage;
  final ValueChanged<int>? onStartTalim;
  final ValueChanged<int>? onAddPageToPlan;

  const HifzDersCetveliDialog({
    super.key,
    required this.statusesByPage,
    this.onStartTalim,
    this.onAddPageToPlan,
  });

  static Future<void> show(
    BuildContext context, {
    required Map<int, HifzPageStatus> statusesByPage,
    ValueChanged<int>? onStartTalim,
    ValueChanged<int>? onAddPageToPlan,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => HifzDersCetveliDialog(
        statusesByPage: statusesByPage,
        onStartTalim: onStartTalim,
        onAddPageToPlan: onAddPageToPlan,
      ),
    );
  }

  @override
  State<HifzDersCetveliDialog> createState() => _HifzDersCetveliDialogState();
}

class _HifzDersCetveliDialogState extends State<HifzDersCetveliDialog> {
  int? _selectedPage;

  Color _colorForPage(int page, Color emptyColor) {
    final status = widget.statusesByPage[page];
    if (status == null) return emptyColor;
    if (status.isFading) return const Color(0xFFF97316);
    return switch (status.stage) {
      HifzStage.ham => const Color(0xFFEF4444),
      HifzStage.pismis => const Color(0xFFF59E0B),
      HifzStage.has => const Color(0xFF10B981),
      HifzStage.newPage => emptyColor,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final emptyColor =
        isDark ? const Color(0xFF2C3933) : const Color(0xFFE2ECE8);
    final cardBg = isDark ? const Color(0xFF1E2622) : Colors.white;
    final selected = _selectedPage;

    return AlertDialog(
      backgroundColor: cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Row(
        children: [
          Text('📊 ', style: TextStyle(fontSize: 20)),
          Expanded(
            child: Text(
              '604 Sayfa Ders Cetveli',
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        height: 410,
        child: Column(
          children: [
            const Text(
              '30 Cüz + Amme Sonu (604 Sayfa) · Sayfaya dokunun',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 20,
                  crossAxisSpacing: 2,
                  mainAxisSpacing: 2,
                ),
                itemCount: 604,
                itemBuilder: (_, idx) {
                  final page = idx + 1;
                  final cellColor = _colorForPage(page, emptyColor);
                  final isSelected = selected == page;
                  return Tooltip(
                    message: 'Sayfa $page',
                    child: InkWell(
                      onTap: () => setState(() => _selectedPage = page),
                      borderRadius: BorderRadius.circular(2),
                      child: Container(
                        decoration: BoxDecoration(
                          color: cellColor,
                          borderRadius: BorderRadius.circular(2),
                          border: isSelected
                              ? Border.all(
                                  color: isDark ? Colors.white : Colors.black87,
                                  width: 1.5,
                                )
                              : null,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            if (selected != null)
              _SelectedPageInfoStrip(
                page: selected,
                status: widget.statusesByPage[selected],
                isDark: isDark,
                onStartTalim: widget.onStartTalim == null
                    ? null
                    : () {
                        Navigator.of(context).pop();
                        widget.onStartTalim!(selected);
                      },
                onAddPage: widget.onAddPageToPlan == null
                    ? null
                    : () {
                        widget.onAddPageToPlan!(selected);
                        Navigator.of(context).pop();
                      },
              )
            else
              _CetvelLegendRow(emptyColor: emptyColor),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Kapat'),
        ),
      ],
    );
  }
}

class _SelectedPageInfoStrip extends StatelessWidget {
  final int page;
  final HifzPageStatus? status;
  final bool isDark;
  final VoidCallback? onStartTalim;
  final VoidCallback? onAddPage;

  const _SelectedPageInfoStrip({
    required this.page,
    required this.status,
    required this.isDark,
    this.onStartTalim,
    this.onAddPage,
  });

  @override
  Widget build(BuildContext context) {
    final surahName = SurahDataProvider.getSurahNameForPage(page);
    final juzNo = SurahDataProvider.getJuzForPage(page);
    final stageLabel = status?.stage.label ?? 'Planda Yok';
    final health = status != null ? ' · Hafıza %${status!.retrievabilityPercent}' : '';

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF26332D) : const Color(0xFFF1F7F4),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sayfa $page · $surahName ($juzNo. Cüz)',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$stageLabel$health',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
          if (status == null && onAddPage != null)
            TextButton(
              onPressed: onAddPage,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
              ),
              child: const Text('Plana Ekle', style: TextStyle(fontSize: 11)),
            ),
          if (onStartTalim != null)
            ElevatedButton(
              onPressed: onStartTalim,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2D7D76),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Talim Başlat', style: TextStyle(fontSize: 11)),
            ),
        ],
      ),
    );
  }
}

class _CetvelLegendRow extends StatelessWidget {
  final Color emptyColor;

  const _CetvelLegendRow({required this.emptyColor});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceEvenly,
      spacing: 10,
      runSpacing: 4,
      children: [
        _CetvelLegendItem(label: 'Boş', color: emptyColor),
        const _CetvelLegendItem(label: 'Ham', color: Color(0xFFEF4444)),
        const _CetvelLegendItem(label: 'Pişmiş', color: Color(0xFFF59E0B)),
        const _CetvelLegendItem(label: 'Has', color: Color(0xFF10B981)),
        const _CetvelLegendItem(label: 'Risk', color: Color(0xFFF97316)),
      ],
    );
  }
}

class _CetvelLegendItem extends StatelessWidget {
  final String label;
  final Color color;

  const _CetvelLegendItem({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
