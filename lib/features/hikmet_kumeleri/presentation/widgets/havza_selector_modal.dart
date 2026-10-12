import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/hikmet_kumeleri/data/sample_havzalar.dart';

class HavzaSelectorModal extends StatelessWidget {
  final int currentHavzaIndex;
  final Set<String> completedHavzaIds;
  final ValueChanged<int> onHavzaSelected;

  const HavzaSelectorModal({
    super.key,
    required this.currentHavzaIndex,
    required this.completedHavzaIds,
    required this.onHavzaSelected,
  });

  static void show(
    BuildContext context, {
    required int currentHavzaIndex,
    required Set<String> completedHavzaIds,
    required ValueChanged<int> onHavzaSelected,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => HavzaSelectorModal(
        currentHavzaIndex: currentHavzaIndex,
        completedHavzaIds: completedHavzaIds,
        onHavzaSelected: (idx) {
          Navigator.of(ctx).pop();
          onHavzaSelected(idx);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final havzalar = SampleHavzalar.allHavzalar;

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkParchmentBg : AppColors.parchmentLight,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: AppColors.varakGold.withValues(alpha: 0.5), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Drag Handle
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MENZİLLER SEFERİ',
                      style: GoogleFonts.cinzel(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        color: AppColors.varakGold,
                      ),
                    ),
                    Text(
                      'Düşünce Havzaları ve Edebi İklimler',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.varakGold.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.varakGold.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    '${completedHavzaIds.length} / ${havzalar.length} Tamamlandı',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.varakGold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),

          // Havza Listesi
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: havzalar.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final havza = havzalar[index];
                final isCurrent = index == currentHavzaIndex;
                final isCompleted = completedHavzaIds.contains(havza.id);

                return InkWell(
                  onTap: () => onHavzaSelected(index),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? AppColors.varakGold.withValues(alpha: isDark ? 0.2 : 0.15)
                          : (isDark ? AppColors.darkParchmentCard : AppColors.parchmentSurface),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isCurrent
                            ? AppColors.varakGold
                            : (isDark ? AppColors.darkParchmentBorder : AppColors.parchmentBorder),
                        width: isCurrent ? 1.8 : 1.0,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // İkon / Mühür Göstergesi
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isCompleted
                                ? AppColors.seljukEmerald.withValues(alpha: 0.2)
                                : (isCurrent
                                    ? AppColors.varakGold.withValues(alpha: 0.2)
                                    : Colors.grey.withValues(alpha: 0.1)),
                            border: Border.all(
                              color: isCompleted
                                  ? AppColors.seljukEmerald
                                  : (isCurrent ? AppColors.varakGold : Colors.grey.withValues(alpha: 0.4)),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            isCompleted ? '✓' : '${index + 1}',
                            style: GoogleFonts.cinzel(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isCompleted
                                  ? AppColors.seljukEmerald
                                  : (isCurrent ? AppColors.varakGold : Colors.grey),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),

                        // Havza Detayları
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      havza.title,
                                      style: GoogleFonts.cinzel(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: isDark ? Colors.white : AppColors.inkPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    havza.century,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 10,
                                      color: isDark ? Colors.white54 : Colors.black45,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                havza.subtitle,
                                style: GoogleFonts.playfairDisplay(
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                  color: AppColors.varakGold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                havza.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  height: 1.4,
                                  color: isDark ? AppColors.darkInkSecondary : AppColors.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
