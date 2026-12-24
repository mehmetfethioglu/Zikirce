/// Engine backend family for offline on-device Hifz speech recognition.
enum HifzLocalEngineKind { muaalemLiteRt, sherpaWhisper }

/// Downloadable verified model pack identifiers.
enum HifzLocalModelPackId { muaalemInt4, muaalemInt8, whisperTiny, whisperBase }

/// User preference for which speech recognition backend Dijital Hoca uses.
enum HifzEnginePreference {
  auto,
  muaalemInt4,
  muaalemInt8,
  whisperTiny,
  whisperBase,
  platformNative,
}

extension HifzEnginePreferenceLabel on HifzEnginePreference {
  String get label => switch (this) {
        HifzEnginePreference.auto => 'Otomatik',
        HifzEnginePreference.muaalemInt4 => 'Muaalem INT4',
        HifzEnginePreference.muaalemInt8 => 'Muaalem INT8',
        HifzEnginePreference.whisperTiny => 'Whisper Tiny',
        HifzEnginePreference.whisperBase => 'Whisper Base',
        HifzEnginePreference.platformNative => 'Cihaz Yerleşik STT',
      };

  HifzLocalModelPackId? get mappedPackId => switch (this) {
        HifzEnginePreference.muaalemInt4 => HifzLocalModelPackId.muaalemInt4,
        HifzEnginePreference.muaalemInt8 => HifzLocalModelPackId.muaalemInt8,
        HifzEnginePreference.whisperTiny => HifzLocalModelPackId.whisperTiny,
        HifzEnginePreference.whisperBase => HifzLocalModelPackId.whisperBase,
        HifzEnginePreference.auto || HifzEnginePreference.platformNative => null,
      };
}

/// File specification with exact size and optional SHA-256 digest (for LFS weights).
class HifzLocalModelFileSpec {
  final String fileName;
  final String downloadUrl;
  final int expectedBytes;
  final String? sha256;

  const HifzLocalModelFileSpec({
    required this.fileName,
    required this.downloadUrl,
    required this.expectedBytes,
    this.sha256,
  });
}

/// Immutable catalog entry describing an on-device Quran AI model pack.
class HifzLocalModelPack {
  final HifzLocalModelPackId id;
  final HifzLocalEngineKind engineKind;
  final String title;
  final String shortLabel;
  final String subtitle;
  final String capabilityBadge;
  final String licenseLabel;
  final bool requiresQmlAdvisory;
  final bool isRecommended;
  final List<HifzLocalModelFileSpec> files;

  const HifzLocalModelPack({
    required this.id,
    required this.engineKind,
    required this.title,
    required this.shortLabel,
    required this.subtitle,
    required this.capabilityBadge,
    required this.licenseLabel,
    required this.requiresQmlAdvisory,
    required this.isRecommended,
    required this.files,
  });

  int get totalBytes => files.fold<int>(0, (sum, f) => sum + f.expectedBytes);

  String get formattedSize {
    final mb = totalBytes / (1024 * 1024);
    return '~${mb.round()} MB';
  }

  bool get emitsPhonemes => engineKind == HifzLocalEngineKind.muaalemLiteRt;
}

/// Verified ungated public Hugging Face model packs for Zikirce offline Hifz AI.
abstract final class HifzLocalModelCatalog {
  static const String _muaalemBaseUrl =
      'https://huggingface.co/Abdelkareem/muaalem-fastconformer-base-v1-litert-opt/resolve/main/';
  static const String _whisperBaseUrl =
      'https://huggingface.co/Synthesium/quran-whisper-sherpa-onnx/resolve/main/';

  static const HifzLocalModelFileSpec _muaalemProcessor = HifzLocalModelFileSpec(
    fileName: 'processor_step4_f32.tflite',
    downloadUrl: '${_muaalemBaseUrl}processor_step4_f32.tflite',
    expectedBytes: 151168,
    sha256: '215bd324445816b5c6c6b6571466a93f432925a1ff4dd9d6b52ad6fa46c0e216',
  );

  /// Mandatory QML v1.0 advisory in Arabic (must be shown before first use & remain accessible).
  static const String qmlAdvisoryArabic =
      'هذا المعلّم القرآني نموذج ذكاء اصطناعي قد يخطئ؛ فهو للإعانة فقط ولا يُعتمد عليه، '
      'وليس بديلاً عن معلّمٍ مُتقِنٍ مُجاز؛ لأنّ القرآن لا يُؤخذ إلا بالمشافهة.';

  /// Mandatory QML v1.0 advisory in Turkish.
  static const String qmlAdvisoryTurkish =
      'Bu Kur’an öğreticisi hata yapabilen bir yapay zekâ modelidir. Yalnızca yardımcı bir '
      'talim aracıdır ve tek başına güvenilir hüküm kaynağı olarak kabul edilemez; Kur’an-ı '
      'Kerim ancak müşâfehe yoluyla ehil ve icâzetli bir hocadan öğrenildiğinden hocanın yerini tutmaz.';

  /// Mandatory QML v1.0 advisory in English.
  static const String qmlAdvisoryEnglish =
      'This Quranic Teacher is an artificial-intelligence model that may make mistakes. '
      'It is intended for assistance only and must not be relied upon. It is not a replacement '
      'for a proficient, authorized teacher, because the Quran is only received through oral '
      'transmission (mushafahah).';

  static const String attributionSummary =
      '• Muaalem FastConformer: obadx/muaalem-fastconformer-base-v1 & '
      'Abdelkareem/muaalem-fastconformer-base-v1-litert-opt (Quran Muaalem License 1.0 — '
      'reklamsız, ücretsiz erişim ve AI uyarısı şartlı).\n'
      '• Whisper Kur’an ONNX: tarteel-ai/whisper-{tiny,base}-ar-quran & '
      'Synthesium/quran-whisper-sherpa-onnx (Apache 2.0) + k2-fsa/sherpa-onnx.\n'
      '• Gizlilik: Tüm ses analizi cihaz içinde yapılır; ses kaydı sunucuya gönderilmez ve kalıcı saklanmaz.';

  static const List<HifzLocalModelPack> packs = <HifzLocalModelPack>[
    HifzLocalModelPack(
      id: HifzLocalModelPackId.muaalemInt4,
      engineKind: HifzLocalEngineKind.muaalemLiteRt,
      title: 'Muaalem FastConformer INT4',
      shortLabel: 'Muaalem INT4',
      subtitle: 'Hafif boyutlu canlı akışlı fonem, hareke ve tecvid takibi.',
      capabilityBadge: 'Canlı Fonem & Tecvid',
      licenseLabel: 'QML v1.0',
      requiresQmlAdvisory: true,
      isRecommended: true,
      files: <HifzLocalModelFileSpec>[
        _muaalemProcessor,
        HifzLocalModelFileSpec(
          fileName: 'encoder_step4_dropin_int4.tflite',
          downloadUrl: '${_muaalemBaseUrl}encoder_step4_dropin_int4.tflite',
          expectedBytes: 60119672,
          sha256: 'a6a421d80f36bdd4b9985f6921f6f3882496c4536dfe843a10dc2947a2e7960f',
        ),
      ],
    ),
    HifzLocalModelPack(
      id: HifzLocalModelPackId.muaalemInt8,
      engineKind: HifzLocalEngineKind.muaalemLiteRt,
      title: 'Muaalem FastConformer INT8',
      shortLabel: 'Muaalem INT8',
      subtitle: 'Yüksek doğruluklu canlı fonem, hareke ve tecvid takibi (%5.72 QDAT PER).',
      capabilityBadge: 'Canlı Fonem & Tecvid',
      licenseLabel: 'QML v1.0',
      requiresQmlAdvisory: true,
      isRecommended: false,
      files: <HifzLocalModelFileSpec>[
        _muaalemProcessor,
        HifzLocalModelFileSpec(
          fileName: 'encoder_step4_dropin_int8.tflite',
          downloadUrl: '${_muaalemBaseUrl}encoder_step4_dropin_int8.tflite',
          expectedBytes: 118438272,
          sha256: 'c8da60d3b7b273bc0da7933f5b89f18b8892ea4d8cb7843a6029333b264ae118',
        ),
      ],
    ),
    HifzLocalModelPack(
      id: HifzLocalModelPackId.whisperTiny,
      engineKind: HifzLocalEngineKind.sherpaWhisper,
      title: 'Tarteel Whisper Tiny INT8',
      shortLabel: 'Whisper Tiny',
      subtitle: 'Hızlı çevrimdışı ayet ve kelime düzeyinde Arapça ASR (sherpa-onnx).',
      capabilityBadge: 'Kelime Takibi',
      licenseLabel: 'Apache 2.0',
      requiresQmlAdvisory: false,
      isRecommended: false,
      files: <HifzLocalModelFileSpec>[
        HifzLocalModelFileSpec(
          fileName: 'tiny-ar-quran-encoder.int8.onnx',
          downloadUrl: '${_whisperBaseUrl}tiny-ar-quran-encoder.int8.onnx',
          expectedBytes: 12926479,
          sha256: '156a0ad2ce73115311cb0d3d206fa574625bbb668c59304766ee2dc6c1212720',
        ),
        HifzLocalModelFileSpec(
          fileName: 'tiny-ar-quran-decoder.int8.onnx',
          downloadUrl: '${_whisperBaseUrl}tiny-ar-quran-decoder.int8.onnx',
          expectedBytes: 89846458,
          sha256: '5a26d9ccfd65cdc2be8972290a002616e95832add32ba3f4e03cac91f8b43dcc',
        ),
        HifzLocalModelFileSpec(
          fileName: 'tiny-ar-quran-tokens.txt',
          downloadUrl: '${_whisperBaseUrl}tiny-ar-quran-tokens.txt',
          expectedBytes: 816730,
        ),
      ],
    ),
    HifzLocalModelPack(
      id: HifzLocalModelPackId.whisperBase,
      engineKind: HifzLocalEngineKind.sherpaWhisper,
      title: 'Tarteel Whisper Base INT8',
      shortLabel: 'Whisper Base',
      subtitle: 'Genişletilmiş çevrimdışı kelime düzeyinde Kur’an ASR (sherpa-onnx).',
      capabilityBadge: 'Kelime Takibi',
      licenseLabel: 'Apache 2.0',
      requiresQmlAdvisory: false,
      isRecommended: false,
      files: <HifzLocalModelFileSpec>[
        HifzLocalModelFileSpec(
          fileName: 'base-ar-quran-encoder.int8.onnx',
          downloadUrl: '${_whisperBaseUrl}base-ar-quran-encoder.int8.onnx',
          expectedBytes: 29104815,
          sha256: '735f70bcc77ce09dcce1d699b876d0bb4db21171698a845cee894e0c2807cea2',
        ),
        HifzLocalModelFileSpec(
          fileName: 'base-ar-quran-decoder.int8.onnx',
          downloadUrl: '${_whisperBaseUrl}base-ar-quran-decoder.int8.onnx',
          expectedBytes: 130659024,
          sha256: '1b19292bee6eb2bd1514aa80793b580303b2868f8596ccf1bce79c46f3128c2b',
        ),
        HifzLocalModelFileSpec(
          fileName: 'base-ar-quran-tokens.txt',
          downloadUrl: '${_whisperBaseUrl}base-ar-quran-tokens.txt',
          expectedBytes: 816730,
        ),
      ],
    ),
  ];

  static HifzLocalModelPack byId(HifzLocalModelPackId id) {
    return packs.firstWhere((p) => p.id == id);
  }
}
