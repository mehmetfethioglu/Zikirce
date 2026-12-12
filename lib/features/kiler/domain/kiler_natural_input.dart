import 'kiler_catalog.dart';
import 'kiler_core_models.dart';
import 'kiler_market_sources.dart';

/// Editable draft entry before batch insertion into pantry_items.
class DraftPantryAddition {
  final String tag;
  final String name;
  final String emoji;
  final String category;
  final String brand;
  final String unitLabel;
  final StorageZone storageZone;
  final QuantityLevel quantityLevel;
  final int shelfDays;
  final int healthScore;
  final UnbarcodedSourceChannel? sourceChannel;

  const DraftPantryAddition({
    required this.tag,
    required this.name,
    required this.emoji,
    required this.category,
    required this.brand,
    required this.unitLabel,
    required this.storageZone,
    this.quantityLevel = QuantityLevel.full,
    required this.shelfDays,
    this.healthScore = 94,
    this.sourceChannel,
  });

  factory DraftPantryAddition.fromTemplate(
    QuickIngredientTemplate tpl, {
    StorageZone? overrideZone,
    UnbarcodedSourceChannel? sourceChannel,
    int? overrideShelfDays,
    QuantityLevel quantityLevel = QuantityLevel.full,
    String? customName,
    String? customUnit,
  }) {
    final zone = overrideZone ?? tpl.defaultZone;
    final days = overrideShelfDays ??
        (zone == StorageZone.freezer ? 90 : tpl.defaultShelfDays);
    return DraftPantryAddition(
      tag: tpl.tag,
      name: (customName == null || customName.trim().isEmpty)
          ? tpl.name
          : customName.trim(),
      emoji: tpl.emoji,
      category: tpl.category,
      brand: sourceChannel?.defaultBrand ?? 'Mutfak',
      unitLabel: (customUnit == null || customUnit.trim().isEmpty)
          ? tpl.defaultUnit
          : customUnit.trim(),
      storageZone: zone,
      quantityLevel: quantityLevel,
      shelfDays: days,
      healthScore: tpl.defaultHealthScore,
      sourceChannel: sourceChannel,
    );
  }

  DraftPantryAddition copyWith({
    String? tag,
    String? name,
    String? emoji,
    String? category,
    String? brand,
    String? unitLabel,
    StorageZone? storageZone,
    QuantityLevel? quantityLevel,
    int? shelfDays,
    int? healthScore,
    UnbarcodedSourceChannel? sourceChannel,
  }) {
    return DraftPantryAddition(
      tag: tag ?? this.tag,
      name: name ?? this.name,
      emoji: emoji ?? this.emoji,
      category: category ?? this.category,
      brand: brand ?? this.brand,
      unitLabel: unitLabel ?? this.unitLabel,
      storageZone: storageZone ?? this.storageZone,
      quantityLevel: quantityLevel ?? this.quantityLevel,
      shelfDays: shelfDays ?? this.shelfDays,
      healthScore: healthScore ?? this.healthScore,
      sourceChannel: sourceChannel ?? this.sourceChannel,
    );
  }

  PantryItem toPantryItem({int? nowMs}) {
    final int now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    final int safeDays = shelfDays <= 0 ? 3 : shelfDays;
    return PantryItem(
      barcode: null,
      name: name,
      normalizedTag: tag,
      brand: brand,
      category: category,
      storageZone: storageZone,
      quantityLevel: quantityLevel,
      unitLabel: unitLabel,
      healthScore: healthScore,
      addedAt: now,
      expiresAt: now + (safeDays * 86400000),
    );
  }
}

/// Parses free-text unbarcoded market/butcher/home entries into batch drafts.
class NaturalPantryInputParser {
  static final RegExp _splitRegex = RegExp(
    r'[\n,;]+|\s+ve\s+',
    caseSensitive: false,
  );
  static final RegExp _leadingHalfKiloRegex = RegExp(
    r'^yar[iı]m\s*(kilo(?:gram)?|kg|demet|ba[gğ]|paket|kavanoz)\s+',
    caseSensitive: false,
  );
  static final RegExp _leadingNumericUnitRegex = RegExp(
    r'^(\d+(?:[.,]\d+)?)\s*(kilo(?:gram)?|kg|gram|gr|g|litre|lt|l|ml|adet|tane|demet|ba[gğ]|paket|kutu|kavanoz|şişe|sise)\b\s*',
    caseSensitive: false,
  );
  static final RegExp _leadingCountOnlyRegex = RegExp(r'^(\d+)\s+');

  static List<DraftPantryAddition> parseBatch(
    String rawInput, {
    UnbarcodedSourceChannel? fallbackChannel,
    StorageZone? overrideZone,
  }) {
    if (rawInput.trim().isEmpty) return const [];

    final segments = rawInput
        .split(_splitRegex)
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty);

    final List<DraftPantryAddition> drafts = [];
    for (final segment in segments) {
      final parsed = _parseSingleSegment(
        segment,
        fallbackChannel: fallbackChannel,
        overrideZone: overrideZone,
      );
      if (parsed != null) drafts.add(parsed);
    }
    return drafts;
  }

  static ({String? unit, String remaining}) _extractLeadingUnit(String input) {
    final String trimmed = input.trim();
    final halfMatch = _leadingHalfKiloRegex.firstMatch(trimmed);
    if (halfMatch != null) {
      final rawU = IngredientNormalizer.asciiLower(halfMatch.group(1) ?? '');
      final unit = (rawU == 'kg' || rawU.startsWith('kilo'))
          ? '500 gr'
          : 'Yarım ${_normalizeUnitTitle(rawU)}';
      return (unit: unit, remaining: trimmed.substring(halfMatch.end).trim());
    }

    final numUnitMatch = _leadingNumericUnitRegex.firstMatch(trimmed);
    if (numUnitMatch != null) {
      final qty = numUnitMatch.group(1) ?? '1';
      final rawU = IngredientNormalizer.asciiLower(numUnitMatch.group(2) ?? '');
      return (
        unit: '$qty ${_normalizeUnitTitle(rawU)}',
        remaining: trimmed.substring(numUnitMatch.end).trim(),
      );
    }

    final countMatch = _leadingCountOnlyRegex.firstMatch(trimmed);
    if (countMatch != null) {
      return (
        unit: '${countMatch.group(1)} Adet',
        remaining: trimmed.substring(countMatch.end).trim(),
      );
    }

    return (unit: null, remaining: trimmed);
  }

  static DraftPantryAddition? _parseSingleSegment(
    String segment, {
    UnbarcodedSourceChannel? fallbackChannel,
    StorageZone? overrideZone,
  }) {
    final extracted = _extractLeadingUnit(segment);
    final String working = extracted.remaining;
    if (working.isEmpty) return null;

    final clean = IngredientNormalizer.asciiLower(working);
    final resolved = IngredientNormalizer.resolveMetadata(working);

    final bool isHomemadeLongShelf = clean.contains('ev salca') ||
        clean.contains('ev biber') ||
        clean.contains('kavanoz') ||
        clean.contains('kislik') ||
        clean.contains('ev yapimi') ||
        clean.contains('salamura') ||
        clean.contains('tarhana') ||
        clean.contains('kurutulmus');

    final bool isFreshPerishable = resolved.tag == 'kiyma' ||
        resolved.tag == 'kusbasi_et' ||
        resolved.tag == 'kuzu_eti' ||
        resolved.tag == 'tavuk' ||
        resolved.tag == 'balik' ||
        resolved.tag == 'hamsi';

    final StorageZone effectiveZone = overrideZone ??
        (isHomemadeLongShelf && !isFreshPerishable
            ? StorageZone.pantry
            : resolved.defaultZone);

    final int effectiveShelfDays = effectiveZone == StorageZone.freezer
        ? 90
        : (isHomemadeLongShelf && !isFreshPerishable
            ? 180
            : resolved.defaultShelfDays);

    final UnbarcodedSourceChannel channel = fallbackChannel ??
        _inferChannel(clean, resolved.tag, isHomemadeLongShelf);

    final String formattedName = _formatDisplayName(working, resolved.name);

    return DraftPantryAddition.fromTemplate(
      resolved,
      overrideZone: effectiveZone,
      overrideShelfDays: effectiveShelfDays,
      sourceChannel: channel,
      customName: formattedName,
      customUnit: extracted.unit ?? resolved.defaultUnit,
    );
  }

  static UnbarcodedSourceChannel _inferChannel(
    String clean,
    String tag,
    bool isHomemade,
  ) {
    if (clean.contains('koy') ||
        clean.contains('kasap') ||
        tag == 'kiyma' ||
        tag == 'kusbasi_et' ||
        tag == 'kuzu_eti' ||
        tag == 'tavuk' ||
        tag == 'hindi') {
      return UnbarcodedSourceChannel.kasapKoy;
    }
    if (tag == 'hamsi' || tag == 'balik' || clean.contains('balikci')) {
      return UnbarcodedSourceChannel.balikci;
    }
    if (isHomemade ||
        tag == 'salca' ||
        tag == 'sumak_isot' ||
        tag == 'tarhana' ||
        tag == 'eriste') {
      return UnbarcodedSourceChannel.aktarEvYapimi;
    }
    if (tag == 'peynir' ||
        tag == 'kasar' ||
        tag == 'lor_peyniri' ||
        tag == 'yogurt' ||
        tag == 'sut' ||
        tag == 'tereyagi') {
      return UnbarcodedSourceChannel.mandiraKahvalti;
    }
    return UnbarcodedSourceChannel.manavPazar;
  }

  static String _normalizeUnitTitle(String asciiUnit) {
    if (asciiUnit == 'kg' || asciiUnit.startsWith('kilo')) return 'Kg';
    if (asciiUnit == 'gr' || asciiUnit == 'g' || asciiUnit == 'gram') return 'gr';
    if (asciiUnit == 'lt' || asciiUnit == 'l' || asciiUnit == 'litre') return 'Litre';
    if (asciiUnit == 'ml') return 'ml';
    if (asciiUnit == 'bag') return 'Bağ';
    if (asciiUnit == 'sise') return 'Şişe';
    if (asciiUnit == 'tane' || asciiUnit == 'adet') return 'Adet';
    return asciiUnit[0].toUpperCase() + asciiUnit.substring(1);
  }

  static String _formatDisplayName(String userPhrase, String fallback) {
    final cleaned = userPhrase.trim();
    if (cleaned.isEmpty) return fallback;
    if (cleaned.length <= 2) return fallback;
    return cleaned
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }
}
