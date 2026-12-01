import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Rozet ve oyunlaştırma ekranlarının yenilenmesini tetikler.
final badgeRefreshTriggerProvider = StateProvider<int>((ref) => 0);

/// Günlük hedef (`dailyGoalsStatusProvider`) hesabının yenilenmesini tetikler.
final dailyGoalsRefreshTriggerProvider = StateProvider<int>((ref) => 0);
