import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/session/session_providers.dart';
import '../../gamification/providers/gamification_providers.dart';
import '../../gamification/services/daily_streak_service.dart';
import '../data/irfan_question_bank.dart';
import '../data/irfan_repository.dart';
import '../domain/irfan_models.dart';

/// Internal trigger to refresh [irfanDashboardProvider] whenever quiz state mutates.
final irfanRefreshTriggerProvider = StateProvider<int>((ref) => 0);

/// Provides the full static question corpus.
final irfanQuestionBankProvider = Provider<List<IrfanQuestion>>((ref) {
  return IrfanQuestionBank.allQuestions;
});

/// Provides the session-aware [IrfanRepository].
final irfanRepositoryProvider = Provider<IrfanRepository>((ref) {
  return IrfanRepository();
});

/// Reactive summary provider powering the İrfan Meydanı Hub & Bismillah shortcut card.
final irfanDashboardProvider = FutureProvider<IrfanDashboardSummary>((ref) async {
  ref.watch(irfanRefreshTriggerProvider);
  final session = ref.watch(activeSessionProvider);
  final repo = ref.watch(irfanRepositoryProvider);
  return repo.loadDashboardSummary(sessionId: session.id);
});

/// Wallet & reward port (DIP) decoupling İrfan quiz logic from concrete Gamification providers.
abstract interface class IrfanWalletPort {
  Future<bool> spendGold(int amount);
  Future<bool> spendDiamonds(int amount);
  Future<void> addGold(int amount);
  Future<void> addDiamonds(int amount);
  Future<void> unlockBadgeById(String badgeId, String category);
  Future<void> recordDailyStreakActivity();
}

/// Concrete Riverpod wallet adapter implementing [IrfanWalletPort].
class RiverpodIrfanWalletAdapter implements IrfanWalletPort {
  final Ref _ref;

  const RiverpodIrfanWalletAdapter(this._ref);

  GamificationNotifier get _gamification =>
      _ref.read(gamificationNotifierProvider);

  @override
  Future<bool> spendGold(int amount) => _gamification.spendGold(amount);

  @override
  Future<bool> spendDiamonds(int amount) => _gamification.spendDiamonds(amount);

  @override
  Future<void> addGold(int amount) => _gamification.addGold(amount);

  @override
  Future<void> addDiamonds(int amount) => _gamification.addDiamonds(amount);

  @override
  Future<void> unlockBadgeById(String badgeId, String category) =>
      _gamification.unlockBadgeById(badgeId, category);

  @override
  Future<void> recordDailyStreakActivity() async {
    try {
      final db = _ref.read(databaseProvider);
      await DailyStreakService.recordDailyActivity(db);
    } catch (e) {
      debugPrint('[IrfanWalletAdapter] recordDailyStreakActivity error: $e');
    }
  }
}
