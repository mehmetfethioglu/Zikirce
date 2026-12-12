/// Non-intrusive interstitial pacing policy balancing AdMob eCPM with user retention.
class AdFrequencyPolicy {
  static const int recipeDetailGraceOpens = 2;
  static const int recipeDetailInterval = 3;
  static const int scanInterval = 5;
  static const Duration globalCooldown = Duration(seconds: 120);
  static const int maxInterstitialsPerSession = 6;

  final DateTime Function() _nowProvider;
  int _recipeDetailOpens = 0;
  int _sessionInterstitialsShown = 0;
  DateTime? _lastInterstitialShownAt;

  AdFrequencyPolicy({DateTime Function()? nowProvider})
      : _nowProvider = nowProvider ?? DateTime.now;

  int get recipeDetailOpens => _recipeDetailOpens;
  int get sessionInterstitialsShown => _sessionInterstitialsShown;
  DateTime? get lastInterstitialShownAt => _lastInterstitialShownAt;

  bool get _hasExceededSessionCap =>
      _sessionInterstitialsShown >= maxInterstitialsPerSession;

  bool get _isCoolingDown {
    final DateTime? lastShown = _lastInterstitialShownAt;
    if (lastShown == null) return false;
    return _nowProvider().difference(lastShown) < globalCooldown;
  }

  /// Evaluates whether a recipe detail navigation should show a non-intrusive interstitial.
  bool shouldShowForRecipeDetail({
    required bool isAdFree,
    required bool isCustomRecipe,
  }) {
    if (isAdFree || isCustomRecipe) return false;
    _recipeDetailOpens += 1;
    if (_recipeDetailOpens <= recipeDetailGraceOpens) return false;
    if ((_recipeDetailOpens - recipeDetailGraceOpens) % recipeDetailInterval != 0) {
      return false;
    }
    if (_hasExceededSessionCap || _isCoolingDown) return false;
    return true;
  }

  /// Evaluates whether a completed barcode/OCR scan milestone should show an interstitial.
  bool shouldShowForScan({
    required bool isAdFree,
    required int totalScans,
  }) {
    if (isAdFree || totalScans <= 0) return false;
    if (totalScans % scanInterval != 0) return false;
    if (_hasExceededSessionCap || _isCoolingDown) return false;
    return true;
  }

  /// Records that an interstitial ad was actually presented to start global cooldown.
  void markInterstitialShown() {
    _lastInterstitialShownAt = _nowProvider();
    _sessionInterstitialsShown += 1;
  }

  void resetForTest() {
    _recipeDetailOpens = 0;
    _sessionInterstitialsShown = 0;
    _lastInterstitialShownAt = null;
  }
}
