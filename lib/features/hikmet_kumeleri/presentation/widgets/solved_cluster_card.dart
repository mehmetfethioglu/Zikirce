import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/hikmet_kumeleri/domain/models/kinship_cluster_model.dart';

class SolvedClusterCard extends StatefulWidget {
  final KinshipCluster cluster;

  const SolvedClusterCard({
    super.key,
    required this.cluster,
  });

  @override
  State<SolvedClusterCard> createState() => _SolvedClusterCardState();
}

class _SolvedClusterCardState extends State<SolvedClusterCard> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cluster = widget.cluster;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkParchmentCard
            : AppColors.parchmentSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: cluster.accentColor.withValues(alpha: 0.6),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: cluster.accentColor.withValues(alpha: 0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Category Title + Toggle
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: cluster.accentColor.withValues(alpha: isDark ? 0.2 : 0.12),
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(14),
                  bottom: Radius.circular(_isExpanded ? 0 : 14),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: cluster.accentColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      cluster.title.toUpperCase(),
                      style: GoogleFonts.cinzel(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: isDark
                            ? AppColors.varakGoldLight
                            : const Color(0xFF78350F),
                      ),
                    ),
                  ),
                  Icon(
                    _isExpanded ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ],
              ),
            ),
          ),

          // Solved Words Pill Row
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: cluster.words.map((w) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF2A241F)
                        : const Color(0xFFF1E8DA),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: cluster.accentColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    w,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      color: isDark ? Colors.white70 : const Color(0xFF3E2723),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          if (_isExpanded) ...[
            const Divider(height: 16, thickness: 0.8),

            // Illuminated Verse (Altın Yaldızlı Mısra)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('📜', style: TextStyle(fontSize: 12)),
                      const SizedBox(width: 6),
                      Text(
                        'Edebi Mısra',
                        style: GoogleFonts.cinzel(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.varakGold,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF141210)
                          : const Color(0xFFFCF9F3),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.varakGold.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '"${cluster.verse}"',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                            height: 1.5,
                            color: isDark
                                ? AppColors.darkInkPrimary
                                : AppColors.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            '— ${cluster.author}',
                            style: GoogleFonts.cinzel(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.varakGold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Etymology & Root Note
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: cluster.accentColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('🔍', style: TextStyle(fontSize: 11)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Kök & Şerh: ${cluster.etymologyNote}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          height: 1.4,
                          color: isDark ? AppColors.darkInkSecondary : AppColors.inkSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
