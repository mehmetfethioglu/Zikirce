import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/daily_streak/presentation/widgets/daily_streak_modal.dart';
import 'package:lugat/features/daily_streak/providers/daily_streak_provider.dart';
import 'package:lugat/features/hikmet_kumeleri/presentation/widgets/havza_selector_modal.dart';
import 'package:lugat/features/hikmet_kumeleri/presentation/widgets/hikmet_tile_widget.dart';
import 'package:lugat/features/hikmet_kumeleri/presentation/widgets/icazetname_modal.dart';
import 'package:lugat/features/hikmet_kumeleri/presentation/widgets/solved_cluster_card.dart';
import 'package:lugat/features/hikmet_kumeleri/providers/hikmet_kumeleri_provider.dart';
import 'package:lugat/features/isometric_map/providers/ancient_garden_provider.dart';

class HikmetKumeleriScreen extends ConsumerStatefulWidget {
  const HikmetKumeleriScreen({super.key});

  @override
  ConsumerState<HikmetKumeleriScreen> createState() => _HikmetKumeleriScreenState();
}

class _HikmetKumeleriScreenState extends ConsumerState<HikmetKumeleriScreen> {
  bool _hasShownCompletionModal = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(hikmetKumeleriProvider);
    final notifier = ref.read(hikmetKumeleriProvider.notifier);
    final streakState = ref.watch(dailyStreakProvider);
    final gardenCoins = ref.watch(ancientGardenProvider.select((s) => s.coins));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Tamamlandığında veya küme çözüldüğünde tetiklemeler
    ref.listen<HikmetKumeleriState>(hikmetKumeleriProvider, (previous, next) {
      // Küme çözüldüğünde Kütüphane / Yerleşkeye Altın ve Hız Boost'u Aktar
      if (next.solvedClusters.length > (previous?.solvedClusters.length ?? 0)) {
        ref.read(ancientGardenProvider.notifier).applyWordSolvedBoost(isCritical: next.isCompleted);
      }

      if (next.isCompleted && next.icazetname != null && !_hasShownCompletionModal) {
        _hasShownCompletionModal = true;
        // Günlük streak'i uzat
        ref.read(dailyStreakProvider.notifier).recordPuzzleSolved();

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            IcazetnameModal.show(
              context,
              next.icazetname!,
              () {
                _hasShownCompletionModal = false;
                // Sonraki Havzaya geç
                final nextIdx = (next.currentHavzaIndex + 1) % 4;
                notifier.switchHavza(nextIdx);
              },
            );
          }
        });
      }
    });

    final havza = state.currentHavza;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkParchmentBg : AppColors.parchmentLight,
          gradient: isDark ? AppColors.darkGradient : AppColors.parchmentGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              // -------------------------------------------------------------
              // 1. ÜST ZARAFET VE AMBİYANS BARI
              // -------------------------------------------------------------
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Row(
                  children: [
                    // Havza Değiştir / Menziller Butonu
                    InkWell(
                      onTap: () {
                        HavzaSelectorModal.show(
                          context,
                          currentHavzaIndex: state.currentHavzaIndex,
                          completedHavzaIds: state.completedHavzaIds,
                          onHavzaSelected: (idx) {
                            _hasShownCompletionModal = false;
                            notifier.switchHavza(idx);
                          },
                        );
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.varakGold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.varakGold.withValues(alpha: 0.4)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('🗺️', style: TextStyle(fontSize: 13)),
                            const SizedBox(width: 5),
                            Text(
                              'Menziller',
                              style: GoogleFonts.cinzel(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.varakGold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),

                    // Günlük Streak Rozeti
                    InkWell(
                      onTap: () => DailyStreakModal.show(context),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEA580C).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFF97316).withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          children: [
                            const Text('🔥', style: TextStyle(fontSize: 13)),
                            const SizedBox(width: 4),
                            Text(
                              '${streakState.currentStreak}',
                              style: const TextStyle(
                                color: Color(0xFFFDE047),
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Kadim Sikke / Kütüphane Hazinesi
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.varakGold.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.varakGold.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        children: [
                          const Text('🪙', style: TextStyle(fontSize: 13)),
                          const SizedBox(width: 4),
                          Text(
                            '$gardenCoins',
                            style: GoogleFonts.cinzel(
                              color: AppColors.varakGold,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Hata / Mizan Sayacı (Altın Liyakat Kontrolü)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: (state.mistakesCount == 0 ? AppColors.seljukEmerald : Colors.grey)
                            .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: (state.mistakesCount == 0 ? AppColors.seljukEmerald : Colors.grey)
                              .withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            state.mistakesCount == 0 ? '✨ Mühür' : '⚖️ Mizan',
                            style: GoogleFonts.cinzel(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: state.mistakesCount == 0
                                  ? AppColors.seljukEmerald
                                  : (isDark ? Colors.white70 : Colors.black87),
                            ),
                          ),
                          if (state.mistakesCount > 0) ...[
                            const SizedBox(width: 4),
                            Text(
                              '(${state.mistakesCount})',
                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Yeniden Başlat Butonu
                    IconButton(
                      icon: const Icon(Icons.refresh, size: 20),
                      color: isDark ? Colors.white60 : Colors.black54,
                      tooltip: 'Havzayı Baştan Al',
                      onPressed: () {
                        _hasShownCompletionModal = false;
                        notifier.replayCurrentHavza();
                      },
                    ),
                  ],
                ),
              ),

              // -------------------------------------------------------------
              // 2. HAVZA BAŞLIĞI VE MOTTO
              // -------------------------------------------------------------
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
                child: Column(
                  children: [
                    Text(
                      havza.century.toUpperCase(),
                      style: GoogleFonts.cinzel(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2.0,
                        color: AppColors.varakGold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      havza.title,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cinzel(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                        color: isDark ? AppColors.darkInkPrimary : AppColors.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '"${havza.motto}"',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                        color: isDark ? AppColors.darkInkSecondary : AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // -------------------------------------------------------------
              // 3. ÇÖZÜLEN KÜMELER & KELİME TAHTASI (Scrollable Content)
              // -------------------------------------------------------------
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    children: [
                      // Çözülen Kümeler
                      if (state.solvedClusters.isNotEmpty) ...[
                        ...state.solvedClusters.map((cluster) {
                          return SolvedClusterCard(cluster: cluster);
                        }),
                        const SizedBox(height: 8),
                      ],

                      // Kalan Kelimeler Izgarası (Eğer tamamlanmadıysa)
                      if (!state.isCompleted && state.remainingWords.isNotEmpty) ...[
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 1.15,
                          ),
                          itemCount: state.remainingWords.length,
                          itemBuilder: (context, index) {
                            final word = state.remainingWords[index];
                            final isSelected = state.selectedWords.contains(word);
                            final isShaking = state.shakingWords.contains(word);

                            return HikmetTileWidget(
                              word: word,
                              isSelected: isSelected,
                              isShaking: isShaking,
                              onTap: () => notifier.toggleWordSelection(word),
                            );
                          },
                        ),
                      ],

                      // Şerh Fısıltısı Mesajı (Varsa)
                      if (state.hintMessage != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.varakGold.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.varakGold.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            children: [
                              const Text('💡', style: TextStyle(fontSize: 16)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  state.hintMessage!,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? AppColors.varakGoldLight : const Color(0xFF78350F),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),

              // -------------------------------------------------------------
              // 4. ALT AKSİYON BARI (Mühürle & Seçimi Sil & Şerh)
              // -------------------------------------------------------------
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkParchmentSurface : AppColors.parchmentSurface,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  border: Border.all(
                    color: isDark ? AppColors.darkParchmentBorder : AppColors.parchmentBorder,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Şerh Fısıltısı İpucu Butonu
                    IconButton.outlined(
                      onPressed: notifier.requestHint,
                      icon: const Icon(Icons.lightbulb_outline, size: 20),
                      tooltip: 'Şerh Fısıltısı İste',
                      color: AppColors.varakGold,
                    ),
                    const SizedBox(width: 8),

                    // Seçimi Temizle Butonu
                    if (state.selectedWords.isNotEmpty)
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark ? Colors.white70 : Colors.black87,
                          side: BorderSide(
                            color: isDark ? AppColors.darkParchmentBorder : AppColors.parchmentBorder,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: notifier.clearSelection,
                        child: const Text('Sil', style: TextStyle(fontSize: 12)),
                      ),
                    const SizedBox(width: 8),

                    // Ana Eylem: Bağlantıyı Mühürle
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: state.canSubmit ? AppColors.varakGold : Colors.grey.shade400,
                          foregroundColor: const Color(0xFF451A03),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: state.canSubmit ? 4 : 0,
                        ),
                        onPressed: state.canSubmit ? notifier.submitSelection : null,
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: Text(
                          state.selectedWords.length == 4
                              ? 'Bağlantıyı Mühürle (${state.selectedWords.length}/4)'
                              : 'Kelimeleri Seç (${state.selectedWords.length}/4)',
                          style: GoogleFonts.cinzel(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
