import 'package:flutter/foundation.dart';
import 'recipe_models.dart';

/// User taste decision recorded via Mealbird-style right/left swipe.
enum RecipeTasteVote { liked, disliked }

/// Single reversible swipe event stored in [RecipeTasteProfile.history].
class RecipeTasteEvent {
  final String recipeId;
  final RecipeTasteVote vote;
  final RecipeTasteVote? previousVote;
  final int votedAt;

  const RecipeTasteEvent({
    required this.recipeId,
    required this.vote,
    this.previousVote,
    required this.votedAt,
  });

  Map<String, dynamic> toJson() => {
        'recipeId': recipeId,
        'vote': vote.name,
        if (previousVote != null) 'previousVote': previousVote!.name,
        'votedAt': votedAt,
      };

  static RecipeTasteEvent? fromJson(Map<String, dynamic> json) {
    final String id = (json['recipeId'] ?? '').toString().trim();
    final RecipeTasteVote? vote = _parseVote(json['vote']?.toString());
    if (id.isEmpty || vote == null) return null;
    final int votedAt = (json['votedAt'] as num?)?.toInt() ?? 0;
    return RecipeTasteEvent(
      recipeId: id,
      vote: vote,
      previousVote: _parseVote(json['previousVote']?.toString()),
      votedAt: votedAt,
    );
  }

  static RecipeTasteVote? _parseVote(String? raw) {
    if (raw == 'liked') return RecipeTasteVote.liked;
    if (raw == 'disliked') return RecipeTasteVote.disliked;
    return null;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecipeTasteEvent &&
          recipeId == other.recipeId &&
          vote == other.vote &&
          previousVote == other.previousVote &&
          votedAt == other.votedAt;

  @override
  int get hashCode => Object.hash(recipeId, vote, previousVote, votedAt);
}

/// Immutable user taste preference state driving recipe recommendations and weekly plans.
class RecipeTasteProfile {
  static const int maxHistoryEntries = 100;
  static const RecipeTasteProfile empty = RecipeTasteProfile();

  final Set<String> likedIds;
  final Set<String> dislikedIds;
  final List<RecipeTasteEvent> history;

  const RecipeTasteProfile({
    this.likedIds = const {},
    this.dislikedIds = const {},
    this.history = const [],
  });

  bool get isEmpty => likedIds.isEmpty && dislikedIds.isEmpty;
  bool get hasPreferences => likedIds.isNotEmpty || dislikedIds.isNotEmpty;
  int get totalRatedCount => likedIds.length + dislikedIds.length;
  bool get canUndo => history.isNotEmpty;

  bool isLiked(String recipeId) => likedIds.contains(recipeId);
  bool isDisliked(String recipeId) => dislikedIds.contains(recipeId);

  RecipeTasteVote? voteFor(String recipeId) {
    if (likedIds.contains(recipeId)) return RecipeTasteVote.liked;
    if (dislikedIds.contains(recipeId)) return RecipeTasteVote.disliked;
    return null;
  }

  RecipeTasteProfile recordVote(
    String recipeId,
    RecipeTasteVote vote, {
    int? votedAtMs,
  }) {
    final String cleanId = recipeId.trim();
    if (cleanId.isEmpty) return this;
    final RecipeTasteVote? prev = voteFor(cleanId);
    final Set<String> nextLiked = Set<String>.from(likedIds);
    final Set<String> nextDisliked = Set<String>.from(dislikedIds);
    if (vote == RecipeTasteVote.liked) {
      nextDisliked.remove(cleanId);
      nextLiked.add(cleanId);
    } else {
      nextLiked.remove(cleanId);
      nextDisliked.add(cleanId);
    }
    final List<RecipeTasteEvent> nextHistory = [
      ...history,
      RecipeTasteEvent(
        recipeId: cleanId,
        vote: vote,
        previousVote: prev,
        votedAt: votedAtMs ?? DateTime.now().millisecondsSinceEpoch,
      ),
    ];
    final List<RecipeTasteEvent> cappedHistory =
        nextHistory.length > maxHistoryEntries
            ? nextHistory.sublist(nextHistory.length - maxHistoryEntries)
            : nextHistory;
    return RecipeTasteProfile(
      likedIds: Set.unmodifiable(nextLiked),
      dislikedIds: Set.unmodifiable(nextDisliked),
      history: List.unmodifiable(cappedHistory),
    );
  }

  RecipeTasteProfile undoLastVote() {
    if (history.isEmpty) return this;
    final RecipeTasteEvent last = history.last;
    final Set<String> nextLiked = Set<String>.from(likedIds)
      ..remove(last.recipeId);
    final Set<String> nextDisliked = Set<String>.from(dislikedIds)
      ..remove(last.recipeId);
    if (last.previousVote == RecipeTasteVote.liked) {
      nextLiked.add(last.recipeId);
    } else if (last.previousVote == RecipeTasteVote.disliked) {
      nextDisliked.add(last.recipeId);
    }
    return RecipeTasteProfile(
      likedIds: Set.unmodifiable(nextLiked),
      dislikedIds: Set.unmodifiable(nextDisliked),
      history: List.unmodifiable(history.sublist(0, history.length - 1)),
    );
  }

  RecipeTasteProfile clearVote(String recipeId) {
    final String cleanId = recipeId.trim();
    if (!likedIds.contains(cleanId) && !dislikedIds.contains(cleanId)) {
      return this;
    }
    final Set<String> nextLiked = Set<String>.from(likedIds)..remove(cleanId);
    final Set<String> nextDisliked = Set<String>.from(dislikedIds)
      ..remove(cleanId);
    final List<RecipeTasteEvent> nextHistory =
        history.where((e) => e.recipeId != cleanId).toList();
    return RecipeTasteProfile(
      likedIds: Set.unmodifiable(nextLiked),
      dislikedIds: Set.unmodifiable(nextDisliked),
      history: List.unmodifiable(nextHistory),
    );
  }

  RecipeTasteProfile cleared() => empty;

  Map<String, dynamic> toJsonMap() => {
        'likedIds': likedIds.toList(),
        'dislikedIds': dislikedIds.toList(),
        'history': history.map((e) => e.toJson()).toList(),
      };

  static RecipeTasteProfile fromJsonMap(Map<String, dynamic> map) {
    final Set<String> liked = ((map['likedIds'] as List?) ?? const [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    final Set<String> disliked = ((map['dislikedIds'] as List?) ?? const [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .where((e) => !liked.contains(e))
        .toSet();
    final List<RecipeTasteEvent> parsedHistory =
        ((map['history'] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => RecipeTasteEvent.fromJson(Map<String, dynamic>.from(e)))
            .whereType<RecipeTasteEvent>()
            .toList();
    final List<RecipeTasteEvent> capped =
        parsedHistory.length > maxHistoryEntries
            ? parsedHistory.sublist(parsedHistory.length - maxHistoryEntries)
            : parsedHistory;
    return RecipeTasteProfile(
      likedIds: Set.unmodifiable(liked),
      dislikedIds: Set.unmodifiable(disliked),
      history: List.unmodifiable(capped),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecipeTasteProfile &&
          setEquals(likedIds, other.likedIds) &&
          setEquals(dislikedIds, other.dislikedIds) &&
          listEquals(history, other.history);

  @override
  int get hashCode => Object.hash(
        Object.hashAllUnordered(likedIds),
        Object.hashAllUnordered(dislikedIds),
        Object.hashAll(history),
      );
}

/// Precomputed category, region, and non-staple tag taste balance for O(1) recipe scoring.
class RecipeTasteAffinityIndex {
  static const Set<String> _ubiquitousStaples = {
    'tuz',
    'su',
    'zeytinyagi',
    'sivi_yag',
    'tereyagi',
    'sogan',
    'sarimsak',
    'karabiber',
    'pul_biber',
    'seker',
  };

  final RecipeTasteProfile profile;
  final Map<String, int> categoryBalance;
  final Map<String, int> regionBalance;
  final Map<String, int> tagBalance;

  const RecipeTasteAffinityIndex._({
    required this.profile,
    required this.categoryBalance,
    required this.regionBalance,
    required this.tagBalance,
  });

  factory RecipeTasteAffinityIndex.build(
    RecipeTasteProfile profile,
    Iterable<KilerRecipe> recipes,
  ) {
    if (profile.isEmpty) {
      return const RecipeTasteAffinityIndex._(
        profile: RecipeTasteProfile.empty,
        categoryBalance: {},
        regionBalance: {},
        tagBalance: {},
      );
    }
    final Map<String, int> catBal = {};
    final Map<String, int> regBal = {};
    final Map<String, int> tBal = {};

    for (final recipe in recipes) {
      final int delta = profile.isLiked(recipe.id)
          ? 1
          : (profile.isDisliked(recipe.id) ? -1 : 0);
      if (delta == 0) continue;

      catBal[recipe.category] = (catBal[recipe.category] ?? 0) + delta;
      if (recipe.regionId.isNotEmpty) {
        regBal[recipe.regionId] = (regBal[recipe.regionId] ?? 0) + delta;
      }
      for (final tag in recipe.requiredTags) {
        if (_ubiquitousStaples.contains(tag)) continue;
        tBal[tag] = (tBal[tag] ?? 0) + delta;
      }
    }
    return RecipeTasteAffinityIndex._(
      profile: profile,
      categoryBalance: Map.unmodifiable(catBal),
      regionBalance: Map.unmodifiable(regBal),
      tagBalance: Map.unmodifiable(tBal),
    );
  }

  double inferredAffinityFor(KilerRecipe recipe) {
    if (profile.isEmpty) return 0.0;
    final double catScore =
        ((categoryBalance[recipe.category] ?? 0) * 10.0).clamp(-25.0, 25.0);
    final double regScore =
        ((regionBalance[recipe.regionId] ?? 0) * 7.0).clamp(-15.0, 15.0);
    double tagSum = 0.0;
    for (final tag in recipe.requiredTags) {
      if (_ubiquitousStaples.contains(tag)) continue;
      tagSum += (tagBalance[tag] ?? 0) * 6.0;
    }
    return catScore + regScore + tagSum.clamp(-35.0, 35.0);
  }

  double recommendationScoreFor(KilerRecipe recipe) {
    if (profile.isDisliked(recipe.id)) return -400.0;
    final double inferred = inferredAffinityFor(recipe);
    if (profile.isLiked(recipe.id)) return 80.0 + inferred;
    return inferred;
  }

  double planScoreAdjustment(KilerRecipe recipe) {
    if (profile.isDisliked(recipe.id)) return -300.0;
    final double inferred = inferredAffinityFor(recipe);
    if (profile.isLiked(recipe.id)) return 65.0 + (inferred * 0.9);
    return inferred * 0.9;
  }

  List<EvaluatedRecipeMatch> filterPlanPool(
    List<EvaluatedRecipeMatch> eligible,
  ) {
    if (profile.dislikedIds.isEmpty) return eligible;
    final List<EvaluatedRecipeMatch> filtered =
        eligible.where((m) => !profile.isDisliked(m.recipe.id)).toList();
    return filtered.isNotEmpty ? filtered : eligible;
  }

  int compareForRecommendation(
    EvaluatedRecipeMatch a,
    EvaluatedRecipeMatch b, {
    required bool demoteDisliked,
  }) {
    if (demoteDisliked) {
      final bool aDisliked = profile.isDisliked(a.recipe.id);
      final bool bDisliked = profile.isDisliked(b.recipe.id);
      if (aDisliked != bDisliked) {
        return aDisliked ? 1 : -1;
      }
      return 0;
    }
    final double scoreA = recommendationScoreFor(a.recipe);
    final double scoreB = recommendationScoreFor(b.recipe);
    final double diff = scoreB - scoreA;
    if (diff.abs() < 0.5) return 0;
    return diff > 0 ? 1 : -1;
  }

  /// Builds an unrated discovery swipe deck prioritizing profile-safe matches.
  static List<EvaluatedRecipeMatch> buildDiscoverySwipeDeck({
    required List<EvaluatedRecipeMatch> matches,
    required RecipeTasteProfile profile,
    int maxCards = 30,
  }) {
    if (maxCards <= 0) return const [];
    final List<EvaluatedRecipeMatch> unrated =
        matches.where((m) => profile.voteFor(m.recipe.id) == null).toList();
    final List<EvaluatedRecipeMatch> safe =
        unrated.where((m) => m.isProfileSafe).toList();
    final List<EvaluatedRecipeMatch> unsafe =
        unrated.where((m) => !m.isProfileSafe).toList();
    return [...safe, ...unsafe].take(maxCards).toList();
  }

  /// Builds a slot-balanced unrated deck round-robin across the 4 meal slots.
  static List<EvaluatedRecipeMatch> buildBalancedWeeklySwipeDeck({
    required List<EvaluatedRecipeMatch> matches,
    required RecipeTasteProfile profile,
    int maxCards = 24,
  }) {
    if (maxCards <= 0) return const [];
    final List<EvaluatedRecipeMatch> unrated =
        matches.where((m) => profile.voteFor(m.recipe.id) == null).toList();
    final List<EvaluatedRecipeMatch> orderedPool = [
      ...unrated.where((m) => m.isProfileSafe),
      ...unrated.where((m) => !m.isProfileSafe),
    ];
    const List<MealSlot> slotOrder = [
      MealSlot.breakfast,
      MealSlot.soupStarter,
      MealSlot.mainCourse,
      MealSlot.sideSnack,
    ];
    final Map<MealSlot, List<EvaluatedRecipeMatch>> buckets = {
      for (final slot in slotOrder)
        slot: orderedPool
            .where((m) => m.recipe.mealSlots.contains(slot))
            .toList(),
    };
    final List<EvaluatedRecipeMatch> deck = [];
    final Set<String> seenIds = {};
    int round = 0;
    while (deck.length < maxCards) {
      bool addedInRound = false;
      for (final slot in slotOrder) {
        final List<EvaluatedRecipeMatch> bucket = buckets[slot]!;
        if (round < bucket.length) {
          final candidate = bucket[round];
          if (seenIds.add(candidate.recipe.id)) {
            deck.add(candidate);
            if (deck.length >= maxCards) break;
          }
          addedInRound = true;
        }
      }
      if (!addedInRound) break;
      round += 1;
    }
    return deck;
  }
}
