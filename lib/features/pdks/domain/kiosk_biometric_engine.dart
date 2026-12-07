import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'pdks_models.dart';

/// Tekil yüz vektörü (embedding) eşleştirme sonucu.
@immutable
class FaceEmbeddingMatch {
  final int? employeeId;
  final double score;
  final double secondBestScore;
  final bool passedThreshold;

  const FaceEmbeddingMatch({
    required this.employeeId,
    required this.score,
    required this.secondBestScore,
    required this.passedThreshold,
  });
}

/// Çevrimdışı (On-Device) L2-normalizasyonlu kosinüs benzerlik eşleştiricisi.
class FaceEmbeddingMatcher {
  const FaceEmbeddingMatcher._();

  /// Vektörü birim L2 normuna indirger; sıfır vektör için boş liste döndürür.
  static List<double> normalizeL2(List<double> raw) {
    if (raw.isEmpty) return const <double>[];
    double sumSq = 0;
    for (final v in raw) {
      if (!v.isFinite) return const <double>[];
      sumSq += v * v;
    }
    if (sumSq <= 1e-12) return const <double>[];
    final invNorm = 1.0 / math.sqrt(sumSq);
    return raw.map((v) => v * invNorm).toList(growable: false);
  }

  /// İki vektör arasındaki kosinüs benzerliğini `[-1.0, 1.0]` aralığında hesaplar.
  static double cosineSimilarity(List<double> a, List<double> b) {
    if (a.isEmpty || b.isEmpty || a.length != b.length) return -1.0;
    double dot = 0;
    double normA = 0;
    double normB = 0;
    for (int i = 0; i < a.length; i++) {
      final va = a[i];
      final vb = b[i];
      if (!va.isFinite || !vb.isFinite) return -1.0;
      dot += va * vb;
      normA += va * va;
      normB += vb * vb;
    }
    if (normA <= 1e-12 || normB <= 1e-12) return -1.0;
    return (dot / (math.sqrt(normA) * math.sqrt(normB))).clamp(-1.0, 1.0);
  }

  /// En yakın personeli bulur; eşik değeri ve ikinci en yakın kişiyle güvenlik marjını zorunlu kılar.
  static FaceEmbeddingMatch findBestMatch({
    required List<double> queryVector,
    required Map<int, List<double>> enrolledVectors,
    double threshold = 0.78,
    double minMargin = 0.06,
  }) {
    final normalizedQuery = normalizeL2(queryVector);
    if (normalizedQuery.isEmpty || enrolledVectors.isEmpty) {
      return const FaceEmbeddingMatch(
        employeeId: null,
        score: -1.0,
        secondBestScore: -1.0,
        passedThreshold: false,
      );
    }

    int? bestId;
    double bestScore = -1.0;
    double secondScore = -1.0;

    for (final entry in enrolledVectors.entries) {
      final sim = cosineSimilarity(normalizedQuery, entry.value);
      if (sim > bestScore) {
        secondScore = bestScore;
        bestScore = sim;
        bestId = entry.key;
      } else if (sim > secondScore) {
        secondScore = sim;
      }
    }

    final hasMargin = enrolledVectors.length == 1 || (bestScore - secondScore) >= minMargin;
    final passed = bestId != null && bestScore >= threshold && hasMargin;
    return FaceEmbeddingMatch(
      employeeId: passed ? bestId : null,
      score: bestScore,
      secondBestScore: secondScore,
      passedThreshold: passed,
    );
  }
}

/// Kiosk canlılık (anti-spoof) doğrulama adımı.
enum LivenessChallengeType {
  blink('Göz Kırp'),
  turnLeft('Başı Sola Çevir'),
  turnRight('Başı Sağa Çevir'),
  smile('Gülümse');

  final String instruction;
  const LivenessChallengeType(this.instruction);
}

@immutable
class LivenessChallengeSession {
  final String challengeId;
  final List<LivenessChallengeType> steps;
  final DateTime createdAtUtc;
  final DateTime expiresAtUtc;
  final int completedSteps;

  const LivenessChallengeSession({
    required this.challengeId,
    required this.steps,
    required this.createdAtUtc,
    required this.expiresAtUtc,
    this.completedSteps = 0,
  });

  bool isExpiredAt(DateTime nowUtc) => !nowUtc.isBefore(expiresAtUtc);

  bool get isPassed => steps.isNotEmpty && completedSteps >= steps.length;

  LivenessChallengeType? get currentRequiredStep =>
      isPassed ? null : steps[completedSteps];

  LivenessChallengeSession advance() => LivenessChallengeSession(
        challengeId: challengeId,
        steps: steps,
        createdAtUtc: createdAtUtc,
        expiresAtUtc: expiresAtUtc,
        completedSteps: completedSteps + 1,
      );
}

/// Süre sınırlı ve replay korumalı canlılık doğrulama yöneticisi.
class LivenessChallengeController {
  final Set<String> _consumedChallengeIds = <String>{};
  int _counter = 0;

  LivenessChallengeSession createChallenge({
    int stepCount = 2,
    Duration ttl = const Duration(seconds: 15),
    DateTime? nowUtc,
    int? seed,
  }) {
    final now = (nowUtc ?? DateTime.now()).toUtc();
    final clampedCount = stepCount.clamp(1, LivenessChallengeType.values.length);
    final rng = math.Random(seed ?? (now.microsecondsSinceEpoch + _counter));
    final pool = List<LivenessChallengeType>.from(LivenessChallengeType.values);
    final chosen = <LivenessChallengeType>[];
    for (int i = 0; i < clampedCount; i++) {
      final idx = rng.nextInt(pool.length);
      chosen.add(pool.removeAt(idx));
    }
    _counter++;
    return LivenessChallengeSession(
      challengeId: 'liv_${now.microsecondsSinceEpoch}_$_counter',
      steps: chosen,
      createdAtUtc: now,
      expiresAtUtc: now.add(ttl),
    );
  }

  /// Adım doğrulaması yapar; süresi dolmuş veya tüketilmiş oturumları reddeder.
  LivenessChallengeSession verifyStep(
    LivenessChallengeSession session,
    LivenessChallengeType observedAction, {
    DateTime? nowUtc,
  }) {
    final now = (nowUtc ?? DateTime.now()).toUtc();
    if (_consumedChallengeIds.contains(session.challengeId)) {
      throw StateError('Canlılık oturumu daha önce kullanılmış (replay reddedildi).');
    }
    if (session.isExpiredAt(now)) {
      throw StateError('Canlılık doğrulama süresi doldu.');
    }
    final expected = session.currentRequiredStep;
    if (expected == null || expected != observedAction) {
      return session;
    }
    final updated = session.advance();
    if (updated.isPassed) {
      _consumedChallengeIds.add(updated.challengeId);
    }
    return updated;
  }
}

class KvkkConsentRequiredException implements Exception {
  final int employeeId;
  final String message;

  const KvkkConsentRequiredException(
    this.employeeId, [
    this.message =
        'Biyometrik yüz şablonu kaydı için Dijital Özlük dosyasında KVKK Açık Rıza belgesi zorunludur.',
  ]);

  @override
  String toString() => message;
}

/// KVKK Açık Rıza zorunluluk kalkanı.
class KioskKvkkConsentGuard {
  const KioskKvkkConsentGuard._();

  static bool hasActiveConsent(
    int employeeId,
    List<PersonnelDocument> documents,
  ) {
    for (final doc in documents) {
      if (doc.employeeId == employeeId &&
          doc.category == PersonnelDocumentCategory.kvkkBiyometrikRiza) {
        return true;
      }
    }
    return false;
  }

  static void requireConsent(
    int employeeId,
    List<PersonnelDocument> documents,
  ) {
    if (!hasActiveConsent(employeeId, documents)) {
      throw KvkkConsentRequiredException(employeeId);
    }
  }
}
