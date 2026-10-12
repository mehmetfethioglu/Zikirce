import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/hikmet_kumeleri/domain/models/kinship_cluster_model.dart';

class IcazetnameModal extends StatelessWidget {
  final IcazetnameModel icazetname;
  final VoidCallback onNextHavza;

  const IcazetnameModal({
    super.key,
    required this.icazetname,
    required this.onNextHavza,
  });

  static void show(BuildContext context, IcazetnameModel icazetname, VoidCallback onNextHavza) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => IcazetnameModal(
        icazetname: icazetname,
        onNextHavza: () {
          Navigator.of(ctx).pop();
          onNextHavza();
        },
      ),
    );
  }

  void _shareIcazetname(BuildContext context) {
    final text = '📜 LÜGAT İCAZETNÂMESİ 📜\n\n'
        'Edebi Havza: ${icazetname.havzaTitle}\n'
        'Liyakat Mertebesi: ${icazetname.rankTitle}\n'
        '${icazetname.isGoldMerit ? "✨ Altın Liyakat Mührü (Kusursuz Tefekkür)" : "Hata Sayısı: ${icazetname.mistakesCount}"}\n\n'
        'Toplanan Mısralar:\n'
        '${icazetname.gatheredVerses.map((v) => "• \"$v\"").join("\n\n")}\n\n'
        'Lisanda estetik, tefekkürde derinlik... 🏛️ Lügat';

    // ignore: deprecated_member_use
    Share.share(text, subject: 'Lügat İcazetnâmesi: ${icazetname.havzaTitle}');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkParchmentBg
              : AppColors.parchmentLight,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.varakGold,
            width: 2.0,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.varakGold.withValues(alpha: 0.35),
              blurRadius: 25,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Tezhip Başlık Deseni
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.varakGold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.varakGold, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('⚜️', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 8),
                    Text(
                      'BÂBI HİKMET',
                      style: GoogleFonts.cinzel(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2.0,
                        color: AppColors.varakGold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text('⚜️', style: TextStyle(fontSize: 14)),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Text(
                'İCAZETNÂME-İ ŞERİF',
                textAlign: TextAlign.center,
                style: GoogleFonts.cinzel(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  color: isDark ? AppColors.varakGoldLight : const Color(0xFF78350F),
                ),
              ),
              const SizedBox(height: 4),

              Text(
                icazetname.havzaTitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.playfairDisplay(
                  fontSize: 15,
                  fontStyle: FontStyle.italic,
                  color: isDark ? Colors.white70 : Colors.black87,
                ),
              ),
              const SizedBox(height: 16),

              // Altın Liyakat Mührü veya Rütbe Rozeti
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.goldShimmer,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.varakGold.withValues(alpha: 0.5),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(color: Colors.white, width: 2.5),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('📜', style: TextStyle(fontSize: 28)),
                    const SizedBox(height: 2),
                    Text(
                      icazetname.isGoldMerit ? 'ALTIN MÜHÜR' : 'LİYAKAT',
                      style: GoogleFonts.cinzel(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF451A03),
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Rütbe Metni
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF25211E)
                      : const Color(0xFFF3ECE0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.varakGold.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      'HAK EDİLEN MERTEBE',
                      style: GoogleFonts.cinzel(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.varakGold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      icazetname.rankTitle,
                      style: GoogleFonts.cinzel(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF2E1065),
                      ),
                    ),
                    if (icazetname.isGoldMerit)
                      Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Text(
                          '✨ Hiçbir hataya düşmeksizin, tam tefekkür ile mühürlendi.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: AppColors.seljukEmerald,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Toplanan Mısralardan Bir Kesit
              Text(
                'HAVZADAN HÂSIL OLAN İRFAN',
                style: GoogleFonts.cinzel(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: isDark ? Colors.white54 : Colors.black54,
                ),
              ),
              const SizedBox(height: 8),

              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF191614) : const Color(0xFFFAF5ED),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                ),
                child: Text(
                  icazetname.gatheredVerses.isNotEmpty
                      ? '"${icazetname.gatheredVerses.first}"\n— ${icazetname.gatheredAuthors.first}'
                      : 'Kelimelerin hikmeti kalbe nakşoldu.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    height: 1.4,
                    color: isDark ? AppColors.darkInkPrimary : AppColors.inkPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.varakGold,
                        side: const BorderSide(color: AppColors.varakGold, width: 1.2),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => _shareIcazetname(context),
                      icon: const Icon(Icons.share_outlined, size: 18),
                      label: Text(
                        'Mührü Paylaş',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.varakGold,
                        foregroundColor: const Color(0xFF451A03),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 4,
                      ),
                      onPressed: onNextHavza,
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      label: Text(
                        'Sonraki Menzil',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
