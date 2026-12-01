import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/session/user_session.dart';
import '../models/user_rank.dart';
import 'gamification_refresh_triggers.dart';

final totalZikirCountProvider = StreamProvider<int>((ref) {
  ref.watch(badgeRefreshTriggerProvider);
  final db = ref.watch(databaseProvider);
  final activeSession = ref.watch(activeSessionProvider);

  return db.select(db.zikirs).watch().asyncMap((zikirs) async {
    final logsSumRow = await db.customSelect(
      'SELECT COALESCE(SUM(count), 0) as total FROM zikir_logs',
      readsFrom: {db.zikirLogs},
    ).getSingleOrNull();
    final logsSum = logsSumRow?.read<int>('total') ?? 0;
    final zikirsSum = zikirs.fold<int>(0, (sum, z) => sum + z.totalCount);

    final prefs = await SharedPreferences.getInstance();
    final isDefault = activeSession.id == UserSession.defaultSessionId;
    final key = isDefault ? 'TotalZikir' : 'TotalZikir_${activeSession.id}';
    final prefsTotal =
        prefs.getInt(key) ?? (isDefault ? prefs.getInt('TotalZikirCount') ?? 0 : 0);
    return max(max(zikirsSum, logsSum), prefsTotal);
  });
});

final currentUserRankProvider = Provider<UserRank>((ref) {
  final totalAsync = ref.watch(totalZikirCountProvider);
  final total = totalAsync.valueOrNull ?? 0;
  return UserRank.calculateRank(total);
});

final unlockedBirdsProvider = FutureProvider<List<BirdSelectionItem>>((ref) async {
  ref.watch(badgeRefreshTriggerProvider);
  final db = ref.watch(databaseProvider);
  final activeSession = ref.watch(activeSessionProvider);
  final prefs = await SharedPreferences.getInstance();

  final totalZikir = ref.watch(totalZikirCountProvider).valueOrNull ?? 0;
  final dbUnlockedList = await db.select(db.unlockedBadges).get();
  final dbUnlockedSet = dbUnlockedList.map((u) => u.badgeId).toSet();

  final allRanks = UserRank.getAllRanks();
  final unlockedRanks = allRanks.where((r) {
    final rankId = 'rank_${r.level.value}';
    final birdKey = r.birdAnimationFile.split('/').last;
    return r.level == UserRankLevel.none ||
        r.requiredZikir <= totalZikir ||
        dbUnlockedSet.contains(rankId) ||
        dbUnlockedSet.contains('bird_${r.birdAnimationFile}') ||
        dbUnlockedSet.contains('bird_$birdKey');
  }).toList();

  final List<BirdSelectionItem> result = [];
  final Set<String> addedFiles = {};

  for (final r in unlockedRanks) {
    if (addedFiles.add(r.birdAnimationFile)) {
      result.add(BirdSelectionItem(
        name: r.name,
        fileName: r.birdAnimationFile,
        badge: r.badge,
      ));
    }
  }

  final isDefault = activeSession.id == UserSession.defaultSessionId;
  final giftKey = isDefault ? 'UnlockedBirds' : 'UnlockedBirds_${activeSession.id}';
  final giftedStr = prefs.getString(giftKey) ??
      (isDefault ? prefs.getString('UnlockedBirds') ?? '' : '');
  if (giftedStr.isNotEmpty) {
    for (final giftFile in giftedStr.split(',').where((s) => s.isNotEmpty)) {
      if (addedFiles.add(giftFile)) {
        final matchedRank = allRanks.firstWhere(
          (r) =>
              r.birdAnimationFile.contains(giftFile) ||
              giftFile.contains(r.birdAnimationFile.split('/').last),
          orElse: () => allRanks.first,
        );
        result.add(BirdSelectionItem(
          name: matchedRank.name,
          fileName: matchedRank.birdAnimationFile,
          badge: '🕊️ Hediye',
        ));
      }
    }
  }

  return result;
});

final selectedBirdItemProvider =
    StateNotifierProvider<SelectedBirdNotifier, BirdSelectionItem>((ref) {
  return SelectedBirdNotifier(ref);
});

class SelectedBirdNotifier extends StateNotifier<BirdSelectionItem> {
  final Ref ref;

  SelectedBirdNotifier(this.ref)
      : super(const BirdSelectionItem(
          name: 'Yeni Başlayan',
          fileName: 'assets/animations/yeni_bird.json',
          badge: '🐣',
        )) {
    _loadSelectedBird();
  }

  String _key(String base, [String? customSessionId]) {
    final sid = customSessionId ?? ref.read(activeSessionProvider).id;
    return sid != UserSession.defaultSessionId ? '${base}_$sid' : base;
  }

  Future<void> reloadForSession([String? targetSessionId]) async {
    await _loadSelectedBird(targetSessionId);
  }

  Future<void> _loadSelectedBird([String? targetSessionId]) async {
    final sid = targetSessionId ?? ref.read(activeSessionProvider).id;
    final isDefault = sid == UserSession.defaultSessionId;
    final prefs = await SharedPreferences.getInstance();
    final savedFile = prefs.getString(_key('SelectedBird', sid)) ??
        (isDefault ? prefs.getString('SelectedBird') : null) ??
        'assets/animations/yeni_bird.json';

    final allRanks = UserRank.getAllRanks();
    final match = allRanks.firstWhere(
      (r) =>
          r.birdAnimationFile == savedFile ||
          savedFile.contains(r.birdAnimationFile.split('/').last) ||
          savedFile.contains(r.name),
      orElse: () => allRanks.first,
    );

    state = BirdSelectionItem(
      name: match.name,
      fileName: match.birdAnimationFile,
      badge: match.badge,
    );
  }

  Future<void> selectBird(BirdSelectionItem bird) async {
    state = bird;
    final prefs = await SharedPreferences.getInstance();
    final sid = ref.read(activeSessionProvider).id;
    final isDefault = sid == UserSession.defaultSessionId;

    await prefs.setString(_key('SelectedBird', sid), bird.fileName);
    await prefs.setString(_key('SelectedBirdAvatar', sid), bird.displayName);
    if (isDefault) {
      await prefs.setString('SelectedBird', bird.fileName);
      await prefs.setString('SelectedBirdAvatar', bird.displayName);
    }
  }
}
