import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Paylaşım kartı hatırlatıcılarının aktiflik bayrağı (`settings_provider` ile senkron).
final shareCardsEnabledFlagProvider = StateProvider<bool>((ref) => true);

/// Hafızlık tekrar hedefi aktiflik bayrağı (`settings_provider` ile senkron).
final hafizlikRepeatGoalEnabledFlagProvider = StateProvider<bool>((ref) => false);
