/// Identifiers for customizable quick-access cards below the home profile header.
enum HomeQuickCardId {
  kaza('kaza'),
  qibla('qibla'),
  goals('goals'),
  hafizlik('hafizlik'),
  tilavet('tilavet'),
  prayerAlerts('prayer_alerts'),
  hatimDuasi('hatim_duasi'),
  fiqh('fiqh');

  final String storageKey;

  const HomeQuickCardId(this.storageKey);

  static const int minSelectedCount = 1;

  static const List<HomeQuickCardId> defaultOrder = <HomeQuickCardId>[
    HomeQuickCardId.kaza,
    HomeQuickCardId.qibla,
    HomeQuickCardId.goals,
  ];

  /// Parses a stored key into [HomeQuickCardId], accepting legacy aliases.
  static HomeQuickCardId? tryParse(String raw) {
    final normalized = raw.trim();
    if (normalized == 'ezber') {
      return HomeQuickCardId.hafizlik;
    }
    for (final value in HomeQuickCardId.values) {
      if (value.storageKey == normalized) {
        return value;
      }
    }
    return null;
  }

  /// Deduplicates and validates persisted card keys, falling back to [defaultOrder].
  static List<HomeQuickCardId> sanitizeSelection(List<String>? rawKeys) {
    if (rawKeys == null) {
      return List<HomeQuickCardId>.from(defaultOrder);
    }
    final seen = <HomeQuickCardId>{};
    final result = <HomeQuickCardId>[];
    for (final raw in rawKeys) {
      final parsed = tryParse(raw);
      if (parsed != null && seen.add(parsed)) {
        result.add(parsed);
      }
    }
    if (result.isEmpty) {
      return List<HomeQuickCardId>.from(defaultOrder);
    }
    return result;
  }
}
