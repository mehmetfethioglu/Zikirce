/// İlk oturumlarda oyuncuyu bunaltmadan alıştıran kademeli zorluk politikası.
abstract final class SessionDifficultyPolicy {
  /// Yeni oyuncuların ilk oturumlarında ek düşünme süresi verir.
  static int onboardingBonusSeconds(int sessionsCompleted) {
    if (sessionsCompleted <= 0) return 45;
    if (sessionsCompleted <= 2) return 25;
    if (sessionsCompleted <= 4) return 10;
    return 0;
  }

  /// Tahtadaki benzersiz hedef kelime sayısını ilk oturumlarda sadeleştirir.
  static int maxUniqueWords(int sessionsCompleted) {
    if (sessionsCompleted <= 0) return 6;
    if (sessionsCompleted <= 2) return 9;
    if (sessionsCompleted <= 4) return 12;
    return 16;
  }

  /// İlk oturumda varsayılan 4+ vecizeyi 2 vecizeyle yumuşatır; oyuncunun
  /// özellikle seçtiği 3 vecize gibi küçük değerleri korur.
  static int effectiveQuoteCount({
    required int requested,
    required int sessionsCompleted,
  }) {
    if (sessionsCompleted <= 0 && requested >= 4) return 2;
    return requested.clamp(1, 6);
  }

  /// İlk oturumda oyuncuya gösterilen nazik başlangıç notu.
  static String? gentleHintBanner(int sessionsCompleted) {
    if (sessionsCompleted <= 0) {
      return 'İlk oturumun! Rahat keşfetmen için ekstra süre ve sade tahta hazırlandı.';
    }
    return null;
  }
}
