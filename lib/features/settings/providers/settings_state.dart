/// Immutable application and per-session user preferences snapshot.
class SettingsState {
  final String userDisplayName;
  final String userProfileImage;
  final bool isDailyZikirGoalEnabled;
  final int dailyZikirGoal;
  final bool isDailyQuranGoalEnabled;
  final int dailyQuranGoal;
  final bool isHafizlikRepeatGoalEnabled;
  final bool isDailyKazaGoalEnabled;
  final int dailyKazaGoal;
  final bool isExcusedModeEnabled;
  final bool isAutoLocalBackupEnabled;
  final bool isKeepScreenAwakeEnabled;
  final bool isStartOnZikirEnabled;
  final bool isShareCardsEnabled;
  final String selectedLanguage;
  final String selectedBirdAvatar;
  final bool isZikirReminderEnabled;
  final String zikirReminderTime;
  final bool isQuranReminderEnabled;
  final String quranReminderTime;
  final bool isNamazReminderEnabled;
  final bool isKazaQuestionEnabled;
  final int kazaQuestionMinutesBefore;
  final String kazaQuestionCustomTime;
  final Map<String, bool> prayerNotifications;
  final Map<String, int> prayerOffsets;
  final Map<String, String> prayerCustomTimes;
  final String selectedDhikrSound;
  final String selectedPrayerSound;
  final String selectedReminderSound;
  final String selectedCongratulationSound;
  final bool isFeraciyeEnabled;
  final int feraciyeMinutesBefore;
  final String feraciyeCustomTime;
  final String feraciyeSound;
  final bool isThursdaySelaEnabled;
  final int thursdaySelaMinutesBefore;
  final String thursdaySelaCustomTime;
  final String thursdaySelaSound;
  final bool isFridaySelaEnabled;
  final int fridaySelaMinutesBefore;
  final String fridaySelaCustomTime;
  final String fridaySelaSound;
  final String selectedQuranTheme;
  final String selectedEzberTheme;
  final bool isBoldArabic;
  final bool isMaskingMode;
  final bool isBlurMode;
  final bool isPlayBesmeleOnStartEnabled;
  final String wordTrackingMode; // 'highlight' | 'arrow'
  final bool isAudioDownloading;
  final bool isAudioDownloadPaused;
  final double audioDownloadProgress;
  final String audioDownloadStatus;
  final int downloadedAudioCount;
  final int totalAudioCount;
  final double audioStorageSizeMb;
  final bool desktopMouseWheelEnabled;
  final bool desktopFullScreenClickEnabled;
  final bool desktopSpaceKeyEnabled;
  final bool desktopEnterKeyEnabled;
  final bool desktopArrowKeysEnabled;

  const SettingsState({
    this.userDisplayName = 'Zâkir',
    this.userProfileImage = 'assets/images/avatar_male_1.png',
    this.isDailyZikirGoalEnabled = true,
    this.dailyZikirGoal = 100,
    this.isDailyQuranGoalEnabled = true,
    this.dailyQuranGoal = 5,
    this.isHafizlikRepeatGoalEnabled = false,
    this.isDailyKazaGoalEnabled = false,
    this.dailyKazaGoal = 1,
    this.isExcusedModeEnabled = false,
    this.isAutoLocalBackupEnabled = true,
    this.isKeepScreenAwakeEnabled = false,
    this.isStartOnZikirEnabled = false,
    this.isShareCardsEnabled = true,
    this.selectedLanguage = 'tr',
    this.selectedBirdAvatar = 'Kuş 1 (Varsayılan)',
    this.isZikirReminderEnabled = true,
    this.zikirReminderTime = '09:00',
    this.isQuranReminderEnabled = true,
    this.quranReminderTime = '21:00',
    this.isNamazReminderEnabled = true,
    this.isKazaQuestionEnabled = true,
    this.kazaQuestionMinutesBefore = 45,
    this.kazaQuestionCustomTime = '',
    this.prayerNotifications = const {
      'İmsak': true,
      'Güneş': true,
      'Öğle': true,
      'İkindi': true,
      'Akşam': true,
      'Yatsı': true,
    },
    this.prayerOffsets = const {
      'İmsak': 0,
      'Güneş': 0,
      'Öğle': 0,
      'İkindi': 0,
      'Akşam': 0,
      'Yatsı': 0,
    },
    this.prayerCustomTimes = const {
      'İmsak': '',
      'Güneş': '',
      'Öğle': '',
      'İkindi': '',
      'Akşam': '',
      'Yatsı': '',
    },
    this.selectedDhikrSound = 'Bülbül Sesi',
    this.selectedPrayerSound = 'Kumru Sesi',
    this.selectedReminderSound = 'Bülbül Sesi',
    this.selectedCongratulationSound = 'Bülbül Sesi',
    this.isFeraciyeEnabled = false,
    this.feraciyeMinutesBefore = 15,
    this.feraciyeCustomTime = '',
    this.feraciyeSound = 'Feraciye Duası',
    this.isThursdaySelaEnabled = false,
    this.thursdaySelaMinutesBefore = 30,
    this.thursdaySelaCustomTime = '',
    this.thursdaySelaSound = 'Salâ Sesi',
    this.isFridaySelaEnabled = false,
    this.fridaySelaMinutesBefore = 45,
    this.fridaySelaCustomTime = '',
    this.fridaySelaSound = 'Salâ Sesi',
    this.selectedQuranTheme = 'Klasik Sarı / Amasya',
    this.selectedEzberTheme = 'Açık / Beyaz',
    this.isBoldArabic = false,
    this.isMaskingMode = false,
    this.isBlurMode = false,
    this.isPlayBesmeleOnStartEnabled = true,
    this.wordTrackingMode = 'highlight',
    this.isAudioDownloading = false,
    this.isAudioDownloadPaused = false,
    this.audioDownloadProgress = 0.0,
    this.audioDownloadStatus = '',
    this.downloadedAudioCount = 0,
    this.totalAudioCount = 6236,
    this.audioStorageSizeMb = 0.0,
    this.desktopMouseWheelEnabled = true,
    this.desktopFullScreenClickEnabled = true,
    this.desktopSpaceKeyEnabled = true,
    this.desktopEnterKeyEnabled = true,
    this.desktopArrowKeysEnabled = true,
  });

  SettingsState copyWith({
    String? userDisplayName, String? userProfileImage,
    bool? isDailyZikirGoalEnabled, int? dailyZikirGoal,
    bool? isDailyQuranGoalEnabled, int? dailyQuranGoal,
    bool? isHafizlikRepeatGoalEnabled, bool? isDailyKazaGoalEnabled, int? dailyKazaGoal,
    bool? isExcusedModeEnabled, bool? isAutoLocalBackupEnabled,
    bool? isKeepScreenAwakeEnabled, bool? isStartOnZikirEnabled, bool? isShareCardsEnabled,
    String? selectedLanguage, String? selectedBirdAvatar,
    bool? isZikirReminderEnabled, String? zikirReminderTime,
    bool? isQuranReminderEnabled, String? quranReminderTime,
    bool? isNamazReminderEnabled, bool? isKazaQuestionEnabled,
    int? kazaQuestionMinutesBefore, String? kazaQuestionCustomTime,
    Map<String, bool>? prayerNotifications, Map<String, int>? prayerOffsets,
    Map<String, String>? prayerCustomTimes, String? selectedDhikrSound,
    String? selectedPrayerSound, String? selectedReminderSound,
    String? selectedCongratulationSound, bool? isFeraciyeEnabled,
    int? feraciyeMinutesBefore, String? feraciyeCustomTime, String? feraciyeSound,
    bool? isThursdaySelaEnabled, int? thursdaySelaMinutesBefore,
    String? thursdaySelaCustomTime, String? thursdaySelaSound,
    bool? isFridaySelaEnabled, int? fridaySelaMinutesBefore,
    String? fridaySelaCustomTime, String? fridaySelaSound,
    String? selectedQuranTheme, String? selectedEzberTheme,
    bool? isBoldArabic, bool? isMaskingMode, bool? isBlurMode,
    bool? isPlayBesmeleOnStartEnabled, String? wordTrackingMode,
    bool? isAudioDownloading, bool? isAudioDownloadPaused,
    double? audioDownloadProgress, String? audioDownloadStatus,
    int? downloadedAudioCount, int? totalAudioCount, double? audioStorageSizeMb,
    bool? desktopMouseWheelEnabled, bool? desktopFullScreenClickEnabled,
    bool? desktopSpaceKeyEnabled, bool? desktopEnterKeyEnabled,
    bool? desktopArrowKeysEnabled,
  }) {
    return SettingsState(
      userDisplayName: userDisplayName ?? this.userDisplayName,
      userProfileImage: userProfileImage ?? this.userProfileImage,
      isDailyZikirGoalEnabled: isDailyZikirGoalEnabled ?? this.isDailyZikirGoalEnabled,
      dailyZikirGoal: dailyZikirGoal ?? this.dailyZikirGoal,
      isDailyQuranGoalEnabled: isDailyQuranGoalEnabled ?? this.isDailyQuranGoalEnabled,
      dailyQuranGoal: dailyQuranGoal ?? this.dailyQuranGoal,
      isHafizlikRepeatGoalEnabled: isHafizlikRepeatGoalEnabled ?? this.isHafizlikRepeatGoalEnabled,
      isDailyKazaGoalEnabled: isDailyKazaGoalEnabled ?? this.isDailyKazaGoalEnabled,
      dailyKazaGoal: dailyKazaGoal ?? this.dailyKazaGoal,
      isExcusedModeEnabled: isExcusedModeEnabled ?? this.isExcusedModeEnabled,
      isAutoLocalBackupEnabled: isAutoLocalBackupEnabled ?? this.isAutoLocalBackupEnabled,
      isKeepScreenAwakeEnabled: isKeepScreenAwakeEnabled ?? this.isKeepScreenAwakeEnabled,
      isStartOnZikirEnabled: isStartOnZikirEnabled ?? this.isStartOnZikirEnabled,
      isShareCardsEnabled: isShareCardsEnabled ?? this.isShareCardsEnabled,
      selectedLanguage: selectedLanguage ?? this.selectedLanguage,
      selectedBirdAvatar: selectedBirdAvatar ?? this.selectedBirdAvatar,
      isZikirReminderEnabled: isZikirReminderEnabled ?? this.isZikirReminderEnabled,
      zikirReminderTime: zikirReminderTime ?? this.zikirReminderTime,
      isQuranReminderEnabled: isQuranReminderEnabled ?? this.isQuranReminderEnabled,
      quranReminderTime: quranReminderTime ?? this.quranReminderTime,
      isNamazReminderEnabled: isNamazReminderEnabled ?? this.isNamazReminderEnabled,
      isKazaQuestionEnabled: isKazaQuestionEnabled ?? this.isKazaQuestionEnabled,
      kazaQuestionMinutesBefore: kazaQuestionMinutesBefore ?? this.kazaQuestionMinutesBefore,
      kazaQuestionCustomTime: kazaQuestionCustomTime ?? this.kazaQuestionCustomTime,
      prayerNotifications: prayerNotifications ?? this.prayerNotifications,
      prayerOffsets: prayerOffsets ?? this.prayerOffsets,
      prayerCustomTimes: prayerCustomTimes ?? this.prayerCustomTimes,
      selectedDhikrSound: selectedDhikrSound ?? this.selectedDhikrSound,
      selectedPrayerSound: selectedPrayerSound ?? this.selectedPrayerSound,
      selectedReminderSound: selectedReminderSound ?? this.selectedReminderSound,
      selectedCongratulationSound: selectedCongratulationSound ?? this.selectedCongratulationSound,
      isFeraciyeEnabled: isFeraciyeEnabled ?? this.isFeraciyeEnabled,
      feraciyeMinutesBefore: feraciyeMinutesBefore ?? this.feraciyeMinutesBefore,
      feraciyeCustomTime: feraciyeCustomTime ?? this.feraciyeCustomTime,
      feraciyeSound: feraciyeSound ?? this.feraciyeSound,
      isThursdaySelaEnabled: isThursdaySelaEnabled ?? this.isThursdaySelaEnabled,
      thursdaySelaMinutesBefore: thursdaySelaMinutesBefore ?? this.thursdaySelaMinutesBefore,
      thursdaySelaCustomTime: thursdaySelaCustomTime ?? this.thursdaySelaCustomTime,
      thursdaySelaSound: thursdaySelaSound ?? this.thursdaySelaSound,
      isFridaySelaEnabled: isFridaySelaEnabled ?? this.isFridaySelaEnabled,
      fridaySelaMinutesBefore: fridaySelaMinutesBefore ?? this.fridaySelaMinutesBefore,
      fridaySelaCustomTime: fridaySelaCustomTime ?? this.fridaySelaCustomTime,
      fridaySelaSound: fridaySelaSound ?? this.fridaySelaSound,
      selectedQuranTheme: selectedQuranTheme ?? this.selectedQuranTheme,
      selectedEzberTheme: selectedEzberTheme ?? this.selectedEzberTheme,
      isBoldArabic: isBoldArabic ?? this.isBoldArabic,
      isMaskingMode: isMaskingMode ?? this.isMaskingMode,
      isBlurMode: isBlurMode ?? this.isBlurMode,
      isPlayBesmeleOnStartEnabled: isPlayBesmeleOnStartEnabled ?? this.isPlayBesmeleOnStartEnabled,
      wordTrackingMode: wordTrackingMode ?? this.wordTrackingMode,
      isAudioDownloading: isAudioDownloading ?? this.isAudioDownloading,
      isAudioDownloadPaused: isAudioDownloadPaused ?? this.isAudioDownloadPaused,
      audioDownloadProgress: audioDownloadProgress ?? this.audioDownloadProgress,
      audioDownloadStatus: audioDownloadStatus ?? this.audioDownloadStatus,
      downloadedAudioCount: downloadedAudioCount ?? this.downloadedAudioCount,
      totalAudioCount: totalAudioCount ?? this.totalAudioCount,
      audioStorageSizeMb: audioStorageSizeMb ?? this.audioStorageSizeMb,
      desktopMouseWheelEnabled: desktopMouseWheelEnabled ?? this.desktopMouseWheelEnabled,
      desktopFullScreenClickEnabled: desktopFullScreenClickEnabled ?? this.desktopFullScreenClickEnabled,
      desktopSpaceKeyEnabled: desktopSpaceKeyEnabled ?? this.desktopSpaceKeyEnabled,
      desktopEnterKeyEnabled: desktopEnterKeyEnabled ?? this.desktopEnterKeyEnabled,
      desktopArrowKeysEnabled: desktopArrowKeysEnabled ?? this.desktopArrowKeysEnabled,
    );
  }
}
