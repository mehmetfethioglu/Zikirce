import 'package:flutter/material.dart';

/// Five ignorance predators that escalate across cumulative distance (Menzil).
enum PredatorKind { wolf, lion, tiger, eagle, dragon }

/// Signature obstacle behavior introduced when each predator leads the chase.
enum PredatorAttackStyle {
  groundRush,
  roarSurge,
  crossPounce,
  aerialDive,
  flameCorridor,
}

@immutable
class PredatorProfile {
  const PredatorProfile({
    required this.kind,
    required this.name,
    required this.title,
    required this.minMeters,
    required this.accentColor,
    required this.glowColor,
    required this.attackStyle,
    required this.warningText,
  });

  final PredatorKind kind;
  final String name;
  final String title;
  final double minMeters;
  final Color accentColor;
  final Color glowColor;
  final PredatorAttackStyle attackStyle;
  final String warningText;
}

/// OCP catalog mapping distance thresholds to the five pursuit predators.
abstract final class PredatorCatalog {
  static const List<PredatorProfile> all = [
    PredatorProfile(
      kind: PredatorKind.wolf,
      name: 'Kurt',
      title: 'Gaflet Kurdu',
      minMeters: 0,
      accentColor: Color(0xFF4F7A82),
      glowColor: Color(0xFF9CD4DF),
      attackStyle: PredatorAttackStyle.groundRush,
      warningText: 'Gaflet Kurdu peşinde!',
    ),
    PredatorProfile(
      kind: PredatorKind.lion,
      name: 'Aslan',
      title: 'Kibir Aslanı',
      minMeters: 180,
      accentColor: Color(0xFFD68D2E),
      glowColor: Color(0xFFF6C65B),
      attackStyle: PredatorAttackStyle.roarSurge,
      warningText: 'Kibir Aslanı kükrüyor!',
    ),
    PredatorProfile(
      kind: PredatorKind.tiger,
      name: 'Kaplan',
      title: 'Hırs Kaplanı',
      minMeters: 360,
      accentColor: Color(0xFFE37A3C),
      glowColor: Color(0xFFFFB070),
      attackStyle: PredatorAttackStyle.crossPounce,
      warningText: 'Hırs Kaplanı şerit kesiyor!',
    ),
    PredatorProfile(
      kind: PredatorKind.eagle,
      name: 'Kartal',
      title: 'Vesvese Kartalı',
      minMeters: 540,
      accentColor: Color(0xFF8FB8C2),
      glowColor: Color(0xFFF2B94B),
      attackStyle: PredatorAttackStyle.aerialDive,
      warningText: 'Vesvese Kartalı dalışta — Aşağı kay!',
    ),
    PredatorProfile(
      kind: PredatorKind.dragon,
      name: 'Ejderha',
      title: 'Cehalet Ejderhası',
      minMeters: 750,
      accentColor: Color(0xFFD94C38),
      glowColor: Color(0xFFFF9845),
      attackStyle: PredatorAttackStyle.flameCorridor,
      warningText: 'Cehalet Ejderhası alev püskürtüyor!',
    ),
  ];

  static PredatorProfile activeForDistance(double cumulativeMeters) {
    PredatorProfile selected = all.first;
    for (final profile in all) {
      if (cumulativeMeters >= profile.minMeters) {
        selected = profile;
      }
    }
    return selected;
  }

  static PredatorProfile byKind(PredatorKind kind) {
    for (final profile in all) {
      if (profile.kind == kind) return profile;
    }
    return all.first;
  }
}
