/// Tüm oyun modlarını tek İrfan Puanı ekonomisinde buluşturan hesaplama kuralları.
abstract final class IrfanScorePolicy {
  /// Medrese kelime avı + vecize tamamlama oturumu için İrfan Puanı hesaplar.
  static int forMedreseSession({
    required int foundWords,
    required int correctGuesses,
    required int stars,
    required int bonusWords,
    required int bestCombo,
  }) {
    return (foundWords * 4) +
        (correctGuesses * 6) +
        (stars * 12) +
        (bonusWords * 4) +
        (bestCombo >= 3 ? 10 : 0);
  }

  /// Günün Tek Vecizesi hızlı ritüeli için İrfan Puanı hesaplar.
  static int forDailySingleQuote({
    required int solvedWords,
    required int elapsedSeconds,
  }) {
    return 25 + (solvedWords * 8) + (elapsedSeconds <= 60 ? 15 : 0);
  }
}
