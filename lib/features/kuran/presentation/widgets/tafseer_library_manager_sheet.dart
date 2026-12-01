import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/meal_service.dart';
import '../../../../core/services/tafseer_service.dart';
import 'tafseer_library_source_cards.dart';

/// İsteğe Bağlı Tefsir & Meâl Kütüphanesi Yönetim Penceresi
class TafseerLibraryManagerSheet extends ConsumerStatefulWidget {
  final VoidCallback? onOpenTafseerReader;

  const TafseerLibraryManagerSheet({super.key, this.onOpenTafseerReader});

  static Future<void> show(
    BuildContext context, {
    VoidCallback? onOpenTafseerReader,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TafseerLibraryManagerSheet(
        onOpenTafseerReader: onOpenTafseerReader,
      ),
    );
  }

  @override
  ConsumerState<TafseerLibraryManagerSheet> createState() =>
      _TafseerLibraryManagerSheetState();
}

class _TafseerLibraryManagerSheetState
    extends ConsumerState<TafseerLibraryManagerSheet> {
  Set<String> _downloadedTafseers = {};
  Set<String> _downloadedMeals = {};
  final Map<String, double> _progressMap = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  Future<void> _refreshStatus() async {
    final tafseerService = ref.read(tafseerServiceProvider);
    final mealService = ref.read(mealServiceProvider);
    final tIds = await tafseerService.getDownloadedSourceIds();
    final Set<String> mIds = {};
    for (final m in MealService.availableSources) {
      if (await mealService.isDownloaded(m.id)) mIds.add(m.id);
    }
    if (!mounted) return;
    setState(() {
      _downloadedTafseers = tIds.toSet();
      _downloadedMeals = mIds;
      _isLoading = false;
    });
  }

  Future<void> _downloadTafseer(TafseerSourceInfo src) async {
    setState(() => _progressMap[src.id] = 0.02);
    final ok = await ref.read(tafseerServiceProvider).downloadSource(
      src.id,
      onProgress: (p) {
        if (mounted) setState(() => _progressMap[src.id] = p);
      },
    );
    if (!mounted) return;
    setState(() => _progressMap.remove(src.id));
    if (ok) {
      await ref.read(activeTafseerSourceProvider.notifier).setSource(src.id);
      await _refreshStatus();
    }
  }

  Future<void> _deleteTafseer(TafseerSourceInfo src) async {
    await ref.read(tafseerServiceProvider).deleteSource(src.id);
    await _refreshStatus();
  }

  Future<void> _downloadMeal(MealSourceInfo src) async {
    setState(() => _progressMap[src.id] = 0.1);
    await ref.read(mealServiceProvider).downloadSource(
      src.id,
      onProgress: (p) {
        if (mounted) setState(() => _progressMap[src.id] = p);
      },
    );
    if (!mounted) return;
    setState(() => _progressMap.remove(src.id));
    await _refreshStatus();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF15191C) : const Color(0xFFFDFBF7);
    final cardBg = isDark ? const Color(0xFF1E2428) : const Color(0xFFF5EFE2);
    final textColor = isDark ? const Color(0xFFF1ECE1) : const Color(0xFF2B2118);
    final subTextColor =
        isDark ? const Color(0xFFA59E92) : const Color(0xFF6B5848);
    final accentColor =
        isDark ? const Color(0xFFD4AF37) : const Color(0xFFA64B2A);
    final activeMealId = ref.watch(activeMealSourceProvider);
    final activeTafseerId = ref.watch(activeTafseerSourceProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      builder: (context, controller) {
        return Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              _LibraryManagerHeader(
                accentColor: accentColor,
                textColor: textColor,
                subTextColor: subTextColor,
                onClose: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _LibraryManagerListBody(
                        controller: controller,
                        cardBg: cardBg,
                        accentColor: accentColor,
                        textColor: textColor,
                        subTextColor: subTextColor,
                        activeMealId: activeMealId,
                        activeTafseerId: activeTafseerId,
                        downloadedTafseers: _downloadedTafseers,
                        downloadedMeals: _downloadedMeals,
                        progressMap: _progressMap,
                        onOpenTafseerReader: widget.onOpenTafseerReader,
                        onSetTafseer: (id) => ref
                            .read(activeTafseerSourceProvider.notifier)
                            .setSource(id),
                        onDownloadTafseer: _downloadTafseer,
                        onDeleteTafseer: _deleteTafseer,
                        onSelectMeal: (id) async {
                          await ref
                              .read(activeMealSourceProvider.notifier)
                              .setSource(id);
                          await _refreshStatus();
                        },
                        onDownloadMeal: _downloadMeal,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LibraryManagerHeader extends StatelessWidget {
  final Color accentColor;
  final Color textColor;
  final Color subTextColor;
  final VoidCallback onClose;

  const _LibraryManagerHeader({
    required this.accentColor,
    required this.textColor,
    required this.subTextColor,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 10),
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: subTextColor.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
          child: Row(
            children: [
              Icon(Icons.library_books_rounded, color: accentColor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Meâl & Tefsir Kütüphanesi',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                    Text(
                      'İsteğe bağlı indirilebilir, telifsiz güvenilir kaynaklar',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: subTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: Icon(Icons.close_rounded, color: subTextColor),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LibraryManagerListBody extends StatelessWidget {
  final ScrollController controller;
  final Color cardBg;
  final Color accentColor;
  final Color textColor;
  final Color subTextColor;
  final String activeMealId;
  final String activeTafseerId;
  final Set<String> downloadedTafseers;
  final Set<String> downloadedMeals;
  final Map<String, double> progressMap;
  final VoidCallback? onOpenTafseerReader;
  final Future<void> Function(String id) onSetTafseer;
  final Future<void> Function(TafseerSourceInfo src) onDownloadTafseer;
  final Future<void> Function(TafseerSourceInfo src) onDeleteTafseer;
  final Future<void> Function(String id) onSelectMeal;
  final Future<void> Function(MealSourceInfo src) onDownloadMeal;

  const _LibraryManagerListBody({
    required this.controller,
    required this.cardBg,
    required this.accentColor,
    required this.textColor,
    required this.subTextColor,
    required this.activeMealId,
    required this.activeTafseerId,
    required this.downloadedTafseers,
    required this.downloadedMeals,
    required this.progressMap,
    required this.onOpenTafseerReader,
    required this.onSetTafseer,
    required this.onDownloadTafseer,
    required this.onDeleteTafseer,
    required this.onSelectMeal,
    required this.onDownloadMeal,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 11.5,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.0,
      color: accentColor,
    );

    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text('TEFSİR KÜLLİYATI (İSTEĞE BAĞLI ÇEVRİMDIŞI PAKETLER)', style: labelStyle),
        const SizedBox(height: 8),
        ...TafseerService.availableSources.map((src) {
          final isDown = downloadedTafseers.contains(src.id);
          return TafseerLibrarySourceCard(
            source: src,
            isDownloaded: isDown,
            isSelected: activeTafseerId == src.id,
            progress: progressMap[src.id],
            cardBg: cardBg,
            accentColor: accentColor,
            textColor: textColor,
            subTextColor: subTextColor,
            onTapCard: () async {
              await onSetTafseer(src.id);
              if (!isDown) await onDownloadTafseer(src);
              if (context.mounted && onOpenTafseerReader != null) {
                Navigator.of(context).pop();
                onOpenTafseerReader!();
              }
            },
            onRead: () async {
              await onSetTafseer(src.id);
              if (context.mounted) {
                Navigator.of(context).pop();
                onOpenTafseerReader?.call();
              }
            },
            onDelete: () => onDeleteTafseer(src),
            onDownload: () async {
              await onDownloadTafseer(src);
              if (context.mounted && onOpenTafseerReader != null) {
                Navigator.of(context).pop();
                onOpenTafseerReader!();
              }
            },
          );
        }),
        const SizedBox(height: 18),
        Text('TÜRKÇE MEÂL KAYNAKLARI (VARSAYILAN MEÂL SEÇİMİ)', style: labelStyle),
        const SizedBox(height: 8),
        ...MealService.availableSources.map(
          (src) => MealLibrarySourceCard(
            source: src,
            isDownloaded: downloadedMeals.contains(src.id),
            isActive: activeMealId == src.id,
            progress: progressMap[src.id],
            cardBg: cardBg,
            accentColor: accentColor,
            textColor: textColor,
            subTextColor: subTextColor,
            onSelect: () => onSelectMeal(src.id),
            onDownload: () => onDownloadMeal(src),
          ),
        ),
      ],
    );
  }
}
