import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Ana ekran widget önizleme sayfası üst bilgilendirme bandı.
class WidgetPreviewInfoBanner extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;

  const WidgetPreviewInfoBanner({
    super.key,
    required this.colors,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.widgets_rounded, color: colors.accent, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.isTurkish
                      ? '10 Zengin Ana Ekran Widget\'ı'
                      : '10 Rich Home Screen Widgets',
                  style: TextStyle(
                    color: colors.primaryText,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.isTurkish
                      ? 'Telefonunuzun ana ekranına ekleyerek vakitleri, zikirlerinizi ve kazalarınızı canlı takip edin.'
                      : 'Add them to your device home screen for real-time prayer times, dhikrs, and kaza tracking.',
                  style: TextStyle(color: colors.secondaryTextAlt, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Her bir ana ekran widget önizlemesini başlık, boyut rozeti ve açıklamayla saran kart.
class WidgetPreviewCard extends StatelessWidget {
  final String title;
  final String sizeLabel;
  final String description;
  final AppThemeColors colors;
  final Widget child;

  const WidgetPreviewCard({
    super.key,
    required this.title,
    required this.sizeLabel,
    required this.description,
    required this.colors,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title,
                  style: TextStyle(
                    color: colors.primaryText,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  sizeLabel,
                  style: TextStyle(
                    color: colors.accent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(color: colors.secondaryTextAlt, fontSize: 11),
          ),
          const SizedBox(height: 14),
          Center(child: child),
        ],
      ),
    );
  }
}

/// Ana ekrana widget ekleme adımlarını gösteren rehber kutusu.
class WidgetPreviewHowToAddGuide extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;

  const WidgetPreviewHowToAddGuide({
    super.key,
    required this.colors,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.touch_app_rounded,
                color: Color(0xFF10B981),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                l10n.isTurkish
                    ? 'Ana Ekrana Nasıl Eklenir?'
                    : 'How to Add to Home Screen?',
                style: TextStyle(
                  color: colors.primaryText,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _WidgetPreviewGuideStep(
            step: '1',
            text: l10n.isTurkish
                ? 'Telefonunuzun ana ekranında boş bir alana basılı tutun.'
                : 'Long-press on an empty area of your device home screen.',
            colors: colors,
          ),
          _WidgetPreviewGuideStep(
            step: '2',
            text: l10n.isTurkish
                ? 'Açılan menüden "Widget\'lar / Araçlar" seçeneğine dokunun.'
                : 'Tap on "Widgets" from the popup menu.',
            colors: colors,
          ),
          _WidgetPreviewGuideStep(
            step: '3',
            text: l10n.isTurkish
                ? 'Listeden "Zikirce" uygulamasını bulun.'
                : 'Find "Zikirce" in the widget list.',
            colors: colors,
          ),
          _WidgetPreviewGuideStep(
            step: '4',
            text: l10n.isTurkish
                ? 'İstediğiniz widget\'ı seçip ana ekranınıza sürükleyip bırakın.'
                : 'Select any of the 10 widgets and drag it to your screen.',
            colors: colors,
          ),
        ],
      ),
    );
  }
}

class _WidgetPreviewGuideStep extends StatelessWidget {
  final String step;
  final String text;
  final AppThemeColors colors;

  const _WidgetPreviewGuideStep({
    required this.step,
    required this.text,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                step,
                style: TextStyle(
                  color: colors.accent,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: colors.secondaryTextAlt, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
