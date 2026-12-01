import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Tanıtım slaytlarında kullanılan ikonlu özellik kartı.
class OnboardingFeatureCard extends StatelessWidget {
  final String icon;
  final String title;
  final String desc;
  final AppThemeColors colors;

  const OnboardingFeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.desc,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.borderStroke.withValues(alpha: 0.8)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: colors.cardBackground, borderRadius: BorderRadius.circular(12)),
            child: Text(icon, style: const TextStyle(fontSize: 20)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: colors.primaryText)),
                const SizedBox(height: 2),
                Text(desc, style: TextStyle(fontSize: 12, color: colors.secondaryTextAlt, height: 1.3)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Slayt 1: Zikirmatik ve Manevi Seriler.
class OnboardingSlideZikir extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;

  const OnboardingSlideZikir({super.key, required this.colors, required this.l10n});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Column(
        children: [
          SizedBox(
            height: 180,
            width: double.infinity,
            child: Lottie.asset('assets/animations/zikirtamamlandi.json', repeat: true, fit: BoxFit.contain),
          ),
          const SizedBox(height: 12),
          Text(l10n.translate('Onboarding_Slide1Title'), style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: colors.primaryText), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(l10n.translate('Onboarding_WelcomeDesc'), style: TextStyle(fontSize: 13, color: colors.secondaryTextAlt, height: 1.4), textAlign: TextAlign.center),
          const SizedBox(height: 20),
          OnboardingFeatureCard(icon: '📿', title: l10n.translate('Onboarding_Slide1Item1Title'), desc: l10n.translate('Onboarding_Slide1Item1Desc'), colors: colors),
          const SizedBox(height: 10),
          OnboardingFeatureCard(icon: '🔥', title: l10n.translate('Onboarding_Slide1Item2Title'), desc: l10n.translate('Onboarding_Slide1Item2Desc'), colors: colors),
          const SizedBox(height: 10),
          OnboardingFeatureCard(icon: '📊', title: l10n.translate('Onboarding_Slide1Item3Title'), desc: l10n.translate('Onboarding_Slide1Item3Desc'), colors: colors),
        ],
      ),
    );
  }
}

/// Slayt 2: Kur'an-ı Kerim ve Hatim.
class OnboardingSlideQuran extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;

  const OnboardingSlideQuran({super.key, required this.colors, required this.l10n});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Column(
        children: [
          SizedBox(
            height: 180,
            width: double.infinity,
            child: Lottie.asset('assets/animations/progress.json', repeat: true, fit: BoxFit.contain),
          ),
          const SizedBox(height: 12),
          Text(l10n.translate('Onboarding_Slide2Title'), style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: colors.primaryText), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            l10n.isTurkish
                ? 'Diyanet mühürlü Mushaf sayfaları, gelişmiş hatim yönetimi ve ayet takipli tilavet.'
                : 'Quran pages with authentic mushaf layout, advanced hatim management, and synchronized audio.',
            style: TextStyle(fontSize: 13, color: colors.secondaryTextAlt, height: 1.4),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          OnboardingFeatureCard(icon: '📖', title: l10n.translate('Onboarding_Slide2Item1Title'), desc: l10n.translate('Onboarding_Slide2Item1Desc'), colors: colors),
          const SizedBox(height: 10),
          OnboardingFeatureCard(icon: '🤝', title: l10n.translate('Onboarding_Slide2Item2Title'), desc: l10n.translate('Onboarding_Slide2Item2Desc'), colors: colors),
          const SizedBox(height: 10),
          OnboardingFeatureCard(icon: '🎙️', title: l10n.translate('Onboarding_Slide2Item3Title'), desc: l10n.translate('Onboarding_Slide2Item3Desc'), colors: colors),
        ],
      ),
    );
  }
}

/// Slayt 3: İnteraktif Ezber, Talim ve Fıkıh.
class OnboardingSlideMemorization extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;

  const OnboardingSlideMemorization({super.key, required this.colors, required this.l10n});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Column(
        children: [
          Container(
            height: 170,
            alignment: Alignment.center,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _OnboardingModeBadge(emoji: '🧩', title: 'Kelime\nBulmaca', color: Color(0xFF10B981)),
                SizedBox(width: 12),
                _OnboardingModeBadge(emoji: '✍️', title: 'Boşluk\nDoldurma', color: Color(0xFF3B82F6)),
                SizedBox(width: 12),
                _OnboardingModeBadge(emoji: '🔗', title: 'Sonraki\nAyet', color: Color(0xFF8B5CF6)),
                SizedBox(width: 12),
                _OnboardingModeBadge(emoji: '🎙️', title: 'Tilavet\nTalimi', color: Color(0xFFF59E0B)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(l10n.translate('Onboarding_Slide3Title'), style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: colors.primaryText), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            l10n.isTurkish
                ? 'Kur\'an ayetlerini oyunlaştırılmış modlarla kolayca ezberleyin, ilmihal ve fıkıh bilgilerine başvurun.'
                : 'Memorize Quran verses easily through interactive modes and explore fiqh references.',
            style: TextStyle(fontSize: 13, color: colors.secondaryTextAlt, height: 1.4),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          OnboardingFeatureCard(icon: '🧠', title: l10n.translate('Onboarding_Slide3Item1Title'), desc: l10n.translate('Onboarding_Slide3Item1Desc'), colors: colors),
          const SizedBox(height: 10),
          OnboardingFeatureCard(icon: '📚', title: l10n.translate('Onboarding_Slide3Item2Title'), desc: l10n.translate('Onboarding_Slide3Item2Desc'), colors: colors),
        ],
      ),
    );
  }
}

class _OnboardingModeBadge extends StatelessWidget {
  final String emoji;
  final String title;
  final Color color;

  const _OnboardingModeBadge({required this.emoji, required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 4),
          Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color, height: 1.1)),
        ],
      ),
    );
  }
}

/// Slayt 4: Namaz Vakitleri, Kaza ve Ana Ekran Widget'ları.
class OnboardingSlidePrayerWidgets extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;

  const OnboardingSlidePrayerWidgets({super.key, required this.colors, required this.l10n});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Column(
        children: [
          Container(
            height: 170,
            alignment: Alignment.center,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF065F46), Color(0xFF047857)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: const Color(0xFF059669).withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 6))],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('🕋', style: TextStyle(fontSize: 42)),
                  SizedBox(width: 14),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hassas Vakitler & Kaza', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      SizedBox(height: 4),
                      Text('9 Ana Ekran Widget Desteği 📱', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(l10n.translate('Onboarding_Slide4Title'), style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: colors.primaryText), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            l10n.isTurkish
                ? 'Dünya genelinde namaz vakitleri, kaza namazı eritme havuzu ve kilit ekranı widget\'ları.'
                : 'Accurate prayer times worldwide, missed prayer tracking, and home screen widgets.',
            style: TextStyle(fontSize: 13, color: colors.secondaryTextAlt, height: 1.4),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          OnboardingFeatureCard(icon: '⏰', title: l10n.translate('Onboarding_Slide4Item1Title'), desc: l10n.translate('Onboarding_Slide4Item1Desc'), colors: colors),
          const SizedBox(height: 10),
          OnboardingFeatureCard(icon: '📱', title: l10n.translate('Onboarding_Slide4Item2Title'), desc: l10n.translate('Onboarding_Slide4Item2Desc'), colors: colors),
          const SizedBox(height: 10),
          OnboardingFeatureCard(
            icon: '⏳',
            title: l10n.isTurkish ? 'Kaza Eritme Havuzu' : 'Missed Prayers Pool',
            desc: l10n.isTurkish ? 'Kaza namazlarınızı düzenli olarak takip edin ve sıfırlayın.' : 'Track and complete your missed prayers regularly.',
            colors: colors,
          ),
        ],
      ),
    );
  }
}
