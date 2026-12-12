import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

/// Shared score and additive-risk color/label helpers for product result UI.
class ProductScoreStyle {
  const ProductScoreStyle._();

  static Color scoreColor(BuildContext context, int score) {
    if (score < 0) return context.accentWarm;
    if (score >= 80) return context.accentPrimary;
    if (score >= 60) return context.accentSecondary;
    if (score >= 40) return context.accentWarm;
    return context.accentDanger;
  }

  static Color scoreTint(BuildContext context, int score) {
    if (score < 0 || (score >= 40 && score < 60)) return context.pastelPeachTint;
    if (score >= 60) return context.pastelSageTint;
    return context.pastelBlushTint;
  }

  static Color riskColor(BuildContext context, String riskLevel) {
    switch (riskLevel.toUpperCase()) {
      case 'TOXIC':
        return context.accentLavender;
      case 'HIGH':
        return context.accentDanger;
      case 'MODERATE':
        return context.accentWarm;
      case 'LOW':
      default:
        return context.accentPrimary;
    }
  }

  static Color riskTint(BuildContext context, String riskLevel) {
    switch (riskLevel.toUpperCase()) {
      case 'TOXIC':
        return context.pastelLavenderTint;
      case 'HIGH':
        return context.pastelBlushTint;
      case 'MODERATE':
        return context.pastelPeachTint;
      case 'LOW':
      default:
        return context.pastelSageTint;
    }
  }

  static String riskLabel(String riskLevel) {
    switch (riskLevel.toUpperCase()) {
      case 'TOXIC':
        return 'Toksik';
      case 'HIGH':
        return 'Yüksek';
      case 'MODERATE':
        return 'Orta';
      case 'LOW':
      default:
        return 'Düşük';
    }
  }
}
