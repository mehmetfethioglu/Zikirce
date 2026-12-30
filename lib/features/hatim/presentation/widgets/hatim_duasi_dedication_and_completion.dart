import 'package:flutter/material.dart';
import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/organic_recommend_milestone_service.dart';

class HatimDuasiCompletionBanner extends StatelessWidget {
  final String hatimTitle;
  final bool isMukabele;
  final bool isCompletionCelebration;
  final OrganicRecommendMilestoneService recommendService;

  const HatimDuasiCompletionBanner({
    super.key,
    required this.hatimTitle,
    required this.isMukabele,
    required this.isCompletionCelebration,
    this.recommendService = const OrganicRecommendMilestoneService(),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF165241), Color(0xFF0C2E24)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFD4AF37), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF165241).withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFD97706).withValues(alpha: 0.4),
                      blurRadius: 12,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  isMukabele ? '👑' : '🏆',
                  style: const TextStyle(fontSize: 26),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD4AF37).withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isCompletionCelebration
                            ? '🎉 Elhamdülillah • Hatim Tamamlandı!'
                            : '✅ Tamamlanan Hatm-i Şerif (604 Sayfa)',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFFE082),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      hatimTitle,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Hatminizin kabulü ve sevabının bağışlanması için matbû hatim duasını okuyabilirsiniz.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFFD4EBE4),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isCompletionCelebration &&
              !TvModeService.isHardwareTv &&
              !TvModeService.isTvModeActive) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const Key('hatim_optional_recommend_btn'),
                onPressed: () => recommendService.launchRecommendShare(
                  isTurkish: Localizations.maybeLocaleOf(context)?.languageCode != 'en',
                  context: context,
                ),
                icon: const Icon(Icons.share_rounded, size: 15, color: Color(0xFFFFE082)),
                label: Text(
                  Localizations.maybeLocaleOf(context)?.languageCode == 'en'
                      ? 'Recommend to Loved Ones'
                      : 'Sevdiklerine Tavsiye Et',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFFFE082)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class HatimDuasiDedicationFooter extends StatelessWidget {
  final Color emeraldColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final double fontScale;

  const HatimDuasiDedicationFooter({
    super.key,
    required this.emeraldColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.fontScale,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: emeraldColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: emeraldColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🕌', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hatim Sevabını Bağışlama (İthaf) Niyeti',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: primaryTextColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Zikirce’de veya matbû Mushaf’tan okuduğunuz hatm-i şerifin sevabını bağışlamak istediğiniz geçmişlerinizin isimlerini kalbinizden geçirerek "Âmin" diyebilir, ardından 1 Fâtiha ve 3 İhlâs-ı Şerîf okuyabilirsiniz.',
                  style: TextStyle(
                    fontSize: 12 * fontScale.clamp(0.9, 1.15),
                    height: 1.45,
                    color: secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
