import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../domain/leaderboard_models.dart';

/// 3 sekmeli puan sıralaması kapsam seçici (Bugün / Bu Hafta / Genel).
class LeaderboardScopeBar extends StatelessWidget {
  const LeaderboardScopeBar({
    super.key,
    required this.selectedScope,
    required this.onSelected,
  });

  final String selectedScope;
  final ValueChanged<String> onSelected;

  static const _tabs = [
    ('daily', 'Bugün'),
    ('weekly', 'Bu Hafta'),
    ('all', 'Genel'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.inkOutline.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          for (final (key, label) in _tabs)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selectedScope == key
                        ? palette.accent
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: selectedScope == key
                          ? Colors.white
                          : palette.inkOutline,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Oyuncuya bir üst sıraya kaç puan kaldığını gösteren teşvik mesajını üretir.
String buildRankEncouragementText({
  required List<DivanCompetitor> entries,
  required int displayTodayPoints,
  String scope = 'daily',
}) {
  if (entries.isEmpty) {
    return switch (scope) {
      'weekly' => 'Yeni hafta başladı! Bu hafta ilk puanı sen kazan.',
      'all' => 'Genel tabloya girmek için bir oturum tamamla!',
      _ => 'Herhangi bir oturumla İrfan sıralamasına katıl!',
    };
  }
  final me = entries.where((e) => e.isCurrentPlayer).firstOrNull;
  if (me == null) {
    return 'Medrese, Günün Vecizesi ve 27 Soru puanını yükseltir!';
  }
  if (me.rank <= 1) {
    return switch (scope) {
      'weekly' => 'Bu haftanın zirvesindesin! Farkı koru.',
      'all' => 'Genel sıralamanın zirvesindesin!',
      _ => 'Zirvedesin! Yeni oturumla puanını büyüt.',
    };
  }
  final prev = entries.where((e) => e.rank == me.rank - 1).firstOrNull;
  if (prev != null) {
    final gap = math.max(1, prev.score - me.score + 1);
    return 'Bir üst sıraya +$gap Puan kaldı!';
  }
  return displayTodayPoints > 0
      ? 'Her oturum puanına eklenir, devam et!'
      : 'Medrese, Günün Vecizesi ve 27 Soru puanını yükseltir!';
}
