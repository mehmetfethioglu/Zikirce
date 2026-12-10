import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/hifz_mistake_entry.dart';
import '../../domain/hifz_workshop_engine.dart';
import '../../providers/ezber_providers.dart';
import 'hifz_workshop_screen.dart';
import 'interactive_talim_screen.dart';

/// Displays pages with tapped hints, lapses, or fading FSRS retrievability for targeted drill.
class HifzMistakeNotebookScreen extends ConsumerWidget {
  const HifzMistakeNotebookScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0F1714) : const Color(0xFFF5F8F6);
    final cardBg = isDark ? const Color(0xFF1A2621) : Colors.white;
    final primaryText =
        isDark ? const Color(0xFFE8F0EC) : const Color(0xFF1E2B27);
    final secondaryText =
        isDark ? const Color(0xFFA2B5AD) : const Color(0xFF506861);
    final accent = isDark ? const Color(0xFF3EA388) : const Color(0xFF2D7D76);
    final borderStroke =
        isDark ? const Color(0xFF2C3E37) : const Color(0xFFDCE8E3);

    final queueAsync = ref.watch(hifzDailyQueueProvider);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Hata & Müteşabih Defteri',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: primaryText,
          ),
        ),
      ),
      body: queueAsync.when(
        data: (queue) {
          final entries = HifzMistakeAnalyzer.extractEntries(queue);
          if (entries.isEmpty) {
            return _EmptyMistakeState(
              accent: accent,
              primaryText: primaryText,
              secondaryText: secondaryText,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            itemCount: entries.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, idx) => _MistakeEntryCard(
              entry: entries[idx],
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryText: primaryText,
              secondaryText: secondaryText,
              accent: accent,
              onPracticeMask: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => HifzWorkshopScreen(
                    pageNumber: entries[idx].pageId,
                    initialStage: HifzWorkshopStage.kademeliPerde,
                  ),
                ),
              ),
              onPracticeBaglama: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => InteractiveTalimScreen(
                    modeKey: 'Baglama',
                    pageNumber: entries[idx].pageId,
                  ),
                ),
              ),
              onClearMistakes: entries[idx].mistakeAyahs.isEmpty
                  ? null
                  : () => ref
                      .read(ezberNotifierProvider)
                      .clearPageMistakes(entries[idx].pageId),
            ),
          );
        },
        loading: () => Center(child: CircularProgressIndicator(color: accent)),
        error: (e, _) => Center(child: Text('Hata: $e')),
      ),
    );
  }
}

class _EmptyMistakeState extends StatelessWidget {
  final Color accent;
  final Color primaryText;
  final Color secondaryText;

  const _EmptyMistakeState({
    required this.accent,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.verified_rounded, size: 56, color: accent),
            const SizedBox(height: 14),
            Text(
              'Hata defteriniz tertemiz ✨',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: primaryText,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Ezber atölyesinde takıldığınız kelimeler veya solmaya başlayan sayfalar burada otomatik toplanır.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: secondaryText, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _MistakeEntryCard extends StatelessWidget {
  final HifzMistakeEntry entry;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryText;
  final Color secondaryText;
  final Color accent;
  final VoidCallback onPracticeMask;
  final VoidCallback onPracticeBaglama;
  final VoidCallback? onClearMistakes;

  const _MistakeEntryCard({
    required this.entry,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryText,
    required this.secondaryText,
    required this.accent,
    required this.onPracticeMask,
    required this.onPracticeBaglama,
    this.onClearMistakes,
  });

  @override
  Widget build(BuildContext context) {
    const amber = Color(0xFFD97706);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: entry.isFading ? amber.withValues(alpha: 0.6) : borderStroke,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: entry.stage.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Sayfa ${entry.pageId}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: entry.stage.color,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${entry.surahName} (${entry.juzNo}. Cüz)',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: primaryText,
                  ),
                ),
              ),
              Text(
                'Hafıza %${entry.retrievabilityPercent}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: entry.isFading ? amber : secondaryText,
                ),
              ),
            ],
          ),
          if (entry.mistakeAyahs.isNotEmpty || entry.lapses > 0) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (entry.lapses > 0)
                  _MistakeTag(label: 'Unutma: ${entry.lapses}x', color: const Color(0xFFEF4444)),
                for (final ayah in entry.mistakeAyahs)
                  _MistakeTag(label: 'Ayet $ayah', color: amber),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: onPracticeMask,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: Size.zero,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.shield_rounded, size: 15),
                label: const Text('Perde ile Tekrar', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
              ),
              OutlinedButton.icon(
                onPressed: onPracticeBaglama,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  minimumSize: Size.zero,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.link_rounded, size: 15),
                label: const Text('Müteşabih Bağlama', style: TextStyle(fontSize: 11.5)),
              ),
              if (onClearMistakes != null)
                TextButton(
                  onPressed: onClearMistakes,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    minimumSize: Size.zero,
                  ),
                  child: const Text('Temizle', style: TextStyle(fontSize: 11.5)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MistakeTag extends StatelessWidget {
  final String label;
  final Color color;

  const _MistakeTag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}
