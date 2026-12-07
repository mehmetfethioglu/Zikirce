import 'package:flutter/foundation.dart';
import 'package:hasibu/core/security/hasibu_security_service.dart';

enum HasibuModule {
  pdksHr('Personel & PDKS', 'Yüz Okutma, Devam/Devamsızlık & İzinler'),
  leanProduction('Yalın Üretim & KPI', '27 İstasyon Akışı & Performans'),
  preAccounting('Ön Muhasebe & Puantaj', 'Hasibu ERP, Cari, Fatura & Üretim'),
  branchStore('Şube & Mağaza', 'Hasibu Mağaza POS, Terazi, Gün Sonu & 360° Denetim'),
  employeePortal('Personel Portalı', 'Özlük, İzin & QR/GPS Yoklama'),
  systemSettings('Ayarlar', 'Şirket, Şube, Cihaz, Vardiya & Personel');

  final String title;
  final String subtitle;
  const HasibuModule(this.title, this.subtitle);

  /// Faz 1 (Personel & PDKS Odaklı Kabuk) aktif modül kapısı (OCP Registry).
  /// Ön Muhasebe, ERP, Şube POS, Bordro ve Yalın Üretim modülleri
  /// aşamalı geçiş için korunur ancak aktif fazda kullanıcı arayüzünden gizlidir.
  static const List<HasibuModule> activePhaseModules = <HasibuModule>[
    HasibuModule.pdksHr,
    HasibuModule.employeePortal,
    HasibuModule.systemSettings,
  ];

  bool get isEnabledInCurrentPhase => activePhaseModules.contains(this);

  static List<HasibuModule> filterActive(Iterable<HasibuModule> modules) {
    final filtered =
        modules.where((m) => m.isEnabledInCurrentPhase).toList(growable: false);
    return filtered.isEmpty
        ? const <HasibuModule>[HasibuModule.employeePortal]
        : filtered;
  }

  static List<HasibuModule> parseCsv(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const <HasibuModule>[HasibuModule.employeePortal];
    }
    final parts = raw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    final matched = HasibuModule.values
        .where((m) => parts.contains(m.name))
        .toList(growable: false);
    return matched.isEmpty
        ? const <HasibuModule>[HasibuModule.employeePortal]
        : matched;
  }

  static String toCsv(List<HasibuModule> modules) {
    if (modules.isEmpty) return HasibuModule.employeePortal.name;
    return modules.map((m) => m.name).join(',');
  }
}

enum UserRole {
  admin('Yönetici / İK'),
  employee('Personel');

  final String label;
  const UserRole(this.label);
}

/// Buluttan geri yükleme (restore) stratejisi.
enum CloudRestoreMode {
  merge(
    'Kayıpsız Birleştir',
    'Mevcut yerel verileri korur, buluttaki yeni ve güncel kayıtları ekler.',
  ),
  replace(
    'Tam Geri Yükle (Üzerine Yaz)',
    'Yerel kayıtları temizler ve buluttaki son yedeğin birebir kopyasını yükler.',
  );

  final String label;
  final String description;
  const CloudRestoreMode(this.label, this.description);
}

/// Aynı şirket ve aynı bulut (Gmail) hesabı altında tanımlanabilen çoklu kullanıcı rolleri.
enum AppUserRole {
  superAdmin(
    'Tam Yönetici',
    UserRole.admin,
    HasibuModule.activePhaseModules,
  ),
  hrManager(
    'İK & PDKS Yöneticisi',
    UserRole.admin,
    <HasibuModule>[HasibuModule.pdksHr, HasibuModule.employeePortal],
  ),
  branchSupervisor(
    'Şube Sorumlusu',
    UserRole.admin,
    <HasibuModule>[HasibuModule.pdksHr, HasibuModule.employeePortal],
  ),
  employee(
    'Personel',
    UserRole.employee,
    <HasibuModule>[HasibuModule.employeePortal],
  );

  final String label;
  final UserRole baseRole;
  final List<HasibuModule> defaultModules;
  const AppUserRole(this.label, this.baseRole, this.defaultModules);

  static AppUserRole fromName(String? raw) {
    if (raw == null || raw.trim().isEmpty) return AppUserRole.hrManager;
    final clean = raw.trim().toLowerCase();
    for (final r in AppUserRole.values) {
      if (r.name.toLowerCase() == clean) return r;
    }
    return AppUserRole.hrManager;
  }
}

/// Çoklu yetkili kullanıcı hesabı (şirket veritabanı ve bulut yedeği içinde eşitlenir).
@immutable
class AppUserAccount {
  final String id;
  final String username;
  final String displayName;
  final String passwordHash;
  final AppUserRole role;
  final List<HasibuModule> allowedModules;
  final int? allowedBranchId;
  final List<int> allowedBranchIds;
  final String? linkedGmail;
  final bool isActive;
  final HasibuThemeMode themeMode;
  final String createdAtIso;

  const AppUserAccount({
    required this.id,
    required this.username,
    required this.displayName,
    required this.passwordHash,
    this.role = AppUserRole.hrManager,
    this.allowedModules = const <HasibuModule>[
      HasibuModule.pdksHr,
      HasibuModule.employeePortal,
    ],
    this.allowedBranchId,
    this.allowedBranchIds = const <int>[],
    this.linkedGmail,
    this.isActive = true,
    this.themeMode = HasibuThemeMode.light,
    required this.createdAtIso,
  });

  static List<int> normalizeBranchIds(
    Iterable<int>? branchIds, {
    int? legacyBranchId,
  }) {
    final unique = <int>{};
    if (branchIds != null) {
      for (final id in branchIds) {
        if (id > 0) unique.add(id);
      }
    }
    if (unique.isEmpty && legacyBranchId != null && legacyBranchId > 0) {
      unique.add(legacyBranchId);
    }
    if (unique.isEmpty) return const <int>[];
    final sorted = unique.toList()..sort();
    return List<int>.unmodifiable(sorted);
  }

  static List<int> parseBranchIdsCsv(
    String? raw, {
    int? legacyBranchId,
  }) {
    final parsed = <int>[];
    if (raw != null && raw.trim().isNotEmpty) {
      for (final part in raw.split(',')) {
        final id = int.tryParse(part.trim());
        if (id != null && id > 0) parsed.add(id);
      }
    }
    return normalizeBranchIds(parsed, legacyBranchId: legacyBranchId);
  }

  static String toBranchIdsCsv(Iterable<int> branchIds) =>
      normalizeBranchIds(branchIds).join(',');

  List<int> get effectiveAllowedBranchIds => normalizeBranchIds(
        allowedBranchIds,
        legacyBranchId: allowedBranchId,
      );

  bool get hasBranchRestriction => effectiveAllowedBranchIds.isNotEmpty;

  AppUserAccount copyWith({
    String? id,
    String? username,
    String? displayName,
    String? passwordHash,
    AppUserRole? role,
    List<HasibuModule>? allowedModules,
    int? Function()? allowedBranchId,
    List<int>? allowedBranchIds,
    String? Function()? linkedGmail,
    bool? isActive,
    HasibuThemeMode? themeMode,
    String? createdAtIso,
  }) {
    final int? nextBranchId;
    final List<int> nextBranchIds;
    if (allowedBranchIds != null) {
      nextBranchIds = normalizeBranchIds(allowedBranchIds);
      nextBranchId = nextBranchIds.isNotEmpty ? nextBranchIds.first : null;
    } else if (allowedBranchId != null) {
      final legacyNext = allowedBranchId();
      nextBranchId = legacyNext;
      nextBranchIds = legacyNext != null && legacyNext > 0
          ? List<int>.unmodifiable(<int>[legacyNext])
          : const <int>[];
    } else {
      nextBranchId = this.allowedBranchId;
      nextBranchIds = this.allowedBranchIds;
    }

    return AppUserAccount(
      id: id ?? this.id,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      passwordHash: passwordHash ?? this.passwordHash,
      role: role ?? this.role,
      allowedModules: allowedModules ?? this.allowedModules,
      allowedBranchId: nextBranchId,
      allowedBranchIds: nextBranchIds,
      linkedGmail: linkedGmail != null ? linkedGmail() : this.linkedGmail,
      isActive: isActive ?? this.isActive,
      themeMode: themeMode ?? this.themeMode,
      createdAtIso: createdAtIso ?? this.createdAtIso,
    );
  }

  Map<String, dynamic> toJson() {
    final effectiveIds = effectiveAllowedBranchIds;
    return {
      'id': id,
      'username': username,
      'displayName': displayName,
      'passwordHash': passwordHash,
      'role': role.name,
      'allowedModules': HasibuModule.toCsv(allowedModules),
      'allowedBranchId': effectiveIds.isNotEmpty ? effectiveIds.first : null,
      'allowedBranchIds': effectiveIds,
      'linkedGmail': linkedGmail,
      'isActive': isActive,
      'themeMode': themeMode.name,
      'createdAtIso': createdAtIso,
    };
  }

  factory AppUserAccount.fromJson(Map<String, dynamic> json) {
    final role = AppUserRole.fromName(json['role'] as String?);
    final rawModules = json['allowedModules'] as String?;
    final legacyBranchId = (json['allowedBranchId'] as num?)?.toInt();
    final rawBranchIds = json['allowedBranchIds'];
    final List<int> parsedBranchIds;
    if (rawBranchIds is Iterable) {
      final ints = <int>[];
      for (final item in rawBranchIds) {
        if (item is num) {
          ints.add(item.toInt());
        } else if (item is String) {
          final parsed = int.tryParse(item.trim());
          if (parsed != null) ints.add(parsed);
        }
      }
      parsedBranchIds = normalizeBranchIds(
        ints,
        legacyBranchId: legacyBranchId,
      );
    } else if (rawBranchIds is String) {
      parsedBranchIds = parseBranchIdsCsv(
        rawBranchIds,
        legacyBranchId: legacyBranchId,
      );
    } else {
      parsedBranchIds = normalizeBranchIds(
        null,
        legacyBranchId: legacyBranchId,
      );
    }

    return AppUserAccount(
      id: json['id'] as String? ?? '',
      username: (json['username'] as String? ?? '').trim().toLowerCase(),
      displayName: json['displayName'] as String? ?? '',
      passwordHash: json['passwordHash'] as String? ?? '',
      role: role,
      allowedModules: rawModules == null || rawModules.trim().isEmpty
          ? role.defaultModules
          : HasibuModule.parseCsv(rawModules),
      allowedBranchId:
          parsedBranchIds.isNotEmpty ? parsedBranchIds.first : null,
      allowedBranchIds: parsedBranchIds,
      linkedGmail: json['linkedGmail'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      themeMode: HasibuThemeMode.fromName(json['themeMode'] as String?),
      createdAtIso:
          json['createdAtIso'] as String? ?? DateTime.now().toIso8601String(),
    );
  }
}

/// Bulut yedeği geri yükleme/birleştirme işlemi detay özeti.
@immutable
class CloudRestoreSummary {
  final CloudRestoreMode mode;
  final int totalAppliedRecords;
  final int branchesCount;
  final int shiftsCount;
  final int departmentsCount;
  final int employeesCount;
  final int attendanceLogsCount;
  final int leaveRecordsCount;
  final int hrRequestsCount;
  final int documentsCount;
  final int appUsersCount;
  final int accountingCount;
  final String sourceDeviceName;
  final String cloudProfileId;
  final String? exportedAtIso;

  const CloudRestoreSummary({
    required this.mode,
    required this.totalAppliedRecords,
    this.branchesCount = 0,
    this.shiftsCount = 0,
    this.departmentsCount = 0,
    this.employeesCount = 0,
    this.attendanceLogsCount = 0,
    this.leaveRecordsCount = 0,
    this.hrRequestsCount = 0,
    this.documentsCount = 0,
    this.appUsersCount = 0,
    this.accountingCount = 0,
    this.sourceDeviceName = 'Bulut Yedeği',
    this.cloudProfileId = 'default',
    this.exportedAtIso,
  });

  String toTurkishSummary() {
    final parts = <String>[
      if (branchesCount > 0) '$branchesCount şube',
      if (shiftsCount > 0) '$shiftsCount vardiya',
      if (departmentsCount > 0) '$departmentsCount bölüm',
      if (employeesCount > 0) '$employeesCount personel',
      if (appUsersCount > 0) '$appUsersCount kullanıcı',
      if (attendanceLogsCount > 0) '$attendanceLogsCount hareket',
      if (leaveRecordsCount > 0) '$leaveRecordsCount izin',
      if (hrRequestsCount > 0) '$hrRequestsCount İK talebi',
      if (documentsCount > 0) '$documentsCount evrak',
      if (accountingCount > 0) '$accountingCount muhasebe kaydı',
    ];
    if (parts.isEmpty) {
      return 'Şirket ayarları güncellendi';
    }
    return parts.join(', ');
  }
}

@immutable
class AuthSession {
  final bool isAuthenticated;
  final String username;
  final String displayName;
  final UserRole role;
  final String? employeeCardNo;
  final List<HasibuModule> allowedModules;
  final String? errorMessage;
  final String? appUserId;
  final int? scopedBranchId;
  final List<int> scopedBranchIds;

  const AuthSession({
    this.isAuthenticated = false,
    this.username = '',
    this.displayName = '',
    this.role = UserRole.admin,
    this.employeeCardNo,
    this.allowedModules = HasibuModule.activePhaseModules,
    this.errorMessage,
    this.appUserId,
    this.scopedBranchId,
    this.scopedBranchIds = const <int>[],
  });

  List<int> get effectiveScopedBranchIds => AppUserAccount.normalizeBranchIds(
        scopedBranchIds,
        legacyBranchId: scopedBranchId,
      );

  bool get isBranchScoped =>
      isAuthenticated && effectiveScopedBranchIds.isNotEmpty;

  bool get isSingleBranchScoped =>
      isAuthenticated && effectiveScopedBranchIds.length == 1;

  bool canAccessBranch(int branchId) =>
      !isBranchScoped || effectiveScopedBranchIds.contains(branchId);

  bool canAccess(HasibuModule module) =>
      module.isEnabledInCurrentPhase && allowedModules.contains(module);

  AuthSession copyWith({
    bool? isAuthenticated,
    String? username,
    String? displayName,
    UserRole? role,
    String? employeeCardNo,
    List<HasibuModule>? allowedModules,
    String? Function()? errorMessage,
    String? Function()? appUserId,
    int? Function()? scopedBranchId,
    List<int>? scopedBranchIds,
  }) {
    final int? nextBranchId;
    final List<int> nextBranchIds;
    if (scopedBranchIds != null) {
      nextBranchIds = AppUserAccount.normalizeBranchIds(scopedBranchIds);
      nextBranchId = nextBranchIds.isNotEmpty ? nextBranchIds.first : null;
    } else if (scopedBranchId != null) {
      final legacyNext = scopedBranchId();
      nextBranchId = legacyNext;
      nextBranchIds = legacyNext != null && legacyNext > 0
          ? List<int>.unmodifiable(<int>[legacyNext])
          : const <int>[];
    } else {
      nextBranchId = this.scopedBranchId;
      nextBranchIds = this.scopedBranchIds;
    }

    return AuthSession(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      employeeCardNo: employeeCardNo ?? this.employeeCardNo,
      allowedModules: allowedModules ?? this.allowedModules,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
      appUserId: appUserId != null ? appUserId() : this.appUserId,
      scopedBranchId: nextBranchId,
      scopedBranchIds: nextBranchIds,
    );
  }
}

enum AttendanceSource {
  tenfeiD35('Tenfei D35 Terminal'),
  mobileQr('Mobil QR Kod'),
  mobileGps('Mobil GPS Konum'),
  kiosk('Tablet Kiosk'),
  manual('Manuel İK Kaydı');

  final String label;
  const AttendanceSource(this.label);
}

enum VerifyMethod {
  face('Yüz Tanıma'),
  fingerprint('Parmak İzi'),
  card('Kart'),
  password('Şifre'),
  mobileQr('Şube QR'),
  mobileGps('GPS Geofence'),
  manual('Manuel Kayıt');

  final String label;
  const VerifyMethod(this.label);
}

enum LeaveType {
  yillikIzin(5, 'Yıllık İzin', true),
  saglikRaporu(6, 'Sağlık Raporu', true),
  ucretliIzin(2, 'Ücretli İzin', true),
  ucretsizIzin(3, 'Ücretsiz İzin', false),
  mazeretIzni(9, 'Mazeret İzni', true),
  disGorev(7, 'Dış Görev İzni', true),
  devamsiz(4, 'Devamsız', false);

  final int code;
  final String label;
  final bool isPaid;
  const LeaveType(this.code, this.label, this.isPaid);

  static LeaveType fromCode(int code) {
    return LeaveType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => LeaveType.ucretsizIzin,
    );
  }
}

enum DailyAttendanceState {
  present('Giriş Yaptı'),
  late('Geç Geldi'),
  onLeave('İzinli'),
  sickReport('Raporlu'),
  publicHoliday('Resmi Tatil'),
  weeklyOff('Hafta Tatili'),
  absent('Devamsız'),
  terminated('İşten Ayrıldı'),
  notYetHired('İşe Başlamadı');

  final String label;
  const DailyAttendanceState(this.label);

  bool get isNonActiveEmployment =>
      this == DailyAttendanceState.terminated ||
      this == DailyAttendanceState.notYetHired;

  bool get isScheduledOffDay =>
      this == DailyAttendanceState.publicHoliday ||
      this == DailyAttendanceState.weeklyOff;
}

@immutable
class PublicHoliday {
  final String id;
  final String dateKey; // YYYY-MM-DD
  final String name;
  final bool isHalfDay;

  const PublicHoliday({
    required this.id,
    required this.dateKey,
    required this.name,
    this.isHalfDay = false,
  });

  PublicHoliday copyWith({
    String? id,
    String? dateKey,
    String? name,
    bool? isHalfDay,
  }) {
    return PublicHoliday(
      id: id ?? this.id,
      dateKey: dateKey ?? this.dateKey,
      name: name ?? this.name,
      isHalfDay: isHalfDay ?? this.isHalfDay,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateKey': dateKey,
        'name': name,
        'isHalfDay': isHalfDay,
      };

  factory PublicHoliday.fromJson(Map<String, dynamic> json) => PublicHoliday(
        id: json['id'] as String? ?? '',
        dateKey: json['dateKey'] as String? ?? '',
        name: json['name'] as String? ?? 'Resmi Tatil',
        isHalfDay: json['isHalfDay'] as bool? ?? false,
      );
}

enum HasibuThemeMode {
  light('Beyaz'),
  mint('Mint'),
  parchment('Parşöment'),
  kraft('Saman Kağıdı'),
  dark('Antrasit'),
  spaceGray('Uzay Gri'),
  oled('OLED Siyahı'),
  system('Sistem');

  final String label;
  const HasibuThemeMode(this.label);

  static const List<HasibuThemeMode> lightPresets = <HasibuThemeMode>[
    light,
    mint,
    parchment,
    kraft,
  ];

  static const List<HasibuThemeMode> darkPresets = <HasibuThemeMode>[
    dark,
    spaceGray,
    oled,
  ];

  bool get isLightPreset =>
      this == light || this == mint || this == parchment || this == kraft;

  bool get isDarkPreset =>
      this == dark || this == spaceGray || this == oled;

  static HasibuThemeMode fromName(String? raw) {
    if (raw == null || raw.trim().isEmpty) return HasibuThemeMode.light;
    final clean = raw.trim().toLowerCase();
    for (final m in HasibuThemeMode.values) {
      if (m.name.toLowerCase() == clean) return m;
    }
    return HasibuThemeMode.light;
  }
}

@immutable
class CompanySettings {
  static const String defaultCompanyName = 'HASİBU İŞLETME YÖNETİMİ';
  static const String defaultAdminPassword = '123';

  final String companyName;
  final bool autoPollEnabled;
  final int autoPollMinutes;
  final String adminUsername;
  final String adminPassword;
  final bool adminPasswordUpdated;
  final String defaultEmployeePin;
  final String syncGmailAccount;
  final String syncFolderPath;
  final String? logoPath;
  final String? logoDataBase64;
  final HasibuThemeMode adminThemeMode;
  final String licenseToken;
  final int lastVerifiedTimestamp;
  final String hardwareFingerprint;
  final bool autoCloudBackupEnabled;
  final int autoCloudBackupMinutes;
  final bool autoCloudBackupOnChange;
  final String cloudProfileId;
  final String cloudProfileLabel;

  const CompanySettings({
    this.companyName = defaultCompanyName,
    this.autoPollEnabled = true,
    this.autoPollMinutes = 5,
    this.adminUsername = 'admin',
    this.adminPassword = defaultAdminPassword,
    this.adminPasswordUpdated = false,
    this.defaultEmployeePin = '1234',
    this.syncGmailAccount = '',
    this.syncFolderPath = '',
    this.logoPath,
    this.logoDataBase64,
    this.adminThemeMode = HasibuThemeMode.light,
    this.licenseToken = '',
    this.lastVerifiedTimestamp = 0,
    this.hardwareFingerprint = '',
    this.autoCloudBackupEnabled = true,
    this.autoCloudBackupMinutes = 30,
    this.autoCloudBackupOnChange = true,
    this.cloudProfileId = 'default',
    this.cloudProfileLabel = 'Ana İşletme Kasası',
  });

  bool get hasCustomCompanyName {
    final trimmed = companyName.trim();
    return trimmed.isNotEmpty && trimmed.toUpperCase() != defaultCompanyName;
  }

  String get displayCompanyNameForLogin =>
      hasCustomCompanyName ? companyName.trim() : 'İşletme Yönetimi';

  bool get isUsingDefaultAdminPassword => HasibuSecurityService.verifyPassword(
        defaultAdminPassword,
        adminPassword,
      );

  bool get requiresInitialAdminPasswordChange =>
      !adminPasswordUpdated && isUsingDefaultAdminPassword;

  CompanySettings copyWith({
    String? companyName,
    bool? autoPollEnabled,
    int? autoPollMinutes,
    String? adminUsername,
    String? adminPassword,
    bool? adminPasswordUpdated,
    String? defaultEmployeePin,
    String? syncGmailAccount,
    String? syncFolderPath,
    String? Function()? logoPath,
    String? Function()? logoDataBase64,
    HasibuThemeMode? adminThemeMode,
    String? licenseToken,
    int? lastVerifiedTimestamp,
    String? hardwareFingerprint,
    bool? autoCloudBackupEnabled,
    int? autoCloudBackupMinutes,
    bool? autoCloudBackupOnChange,
    String? cloudProfileId,
    String? cloudProfileLabel,
  }) {
    return CompanySettings(
      companyName: companyName ?? this.companyName,
      autoPollEnabled: autoPollEnabled ?? this.autoPollEnabled,
      autoPollMinutes: autoPollMinutes ?? this.autoPollMinutes,
      adminUsername: adminUsername ?? this.adminUsername,
      adminPassword: adminPassword ?? this.adminPassword,
      adminPasswordUpdated: adminPasswordUpdated ?? this.adminPasswordUpdated,
      defaultEmployeePin: defaultEmployeePin ?? this.defaultEmployeePin,
      syncGmailAccount: syncGmailAccount ?? this.syncGmailAccount,
      syncFolderPath: syncFolderPath ?? this.syncFolderPath,
      logoPath: logoPath != null ? logoPath() : this.logoPath,
      logoDataBase64:
          logoDataBase64 != null ? logoDataBase64() : this.logoDataBase64,
      adminThemeMode: adminThemeMode ?? this.adminThemeMode,
      licenseToken: licenseToken ?? this.licenseToken,
      lastVerifiedTimestamp:
          lastVerifiedTimestamp ?? this.lastVerifiedTimestamp,
      hardwareFingerprint: hardwareFingerprint ?? this.hardwareFingerprint,
      autoCloudBackupEnabled:
          autoCloudBackupEnabled ?? this.autoCloudBackupEnabled,
      autoCloudBackupMinutes:
          autoCloudBackupMinutes ?? this.autoCloudBackupMinutes,
      autoCloudBackupOnChange:
          autoCloudBackupOnChange ?? this.autoCloudBackupOnChange,
      cloudProfileId: cloudProfileId ?? this.cloudProfileId,
      cloudProfileLabel: cloudProfileLabel ?? this.cloudProfileLabel,
    );
  }

  Map<String, dynamic> toJson() => {
        'companyName': companyName,
        'autoPollEnabled': autoPollEnabled,
        'autoPollMinutes': autoPollMinutes,
        'adminUsername': adminUsername,
        'adminPassword': adminPassword,
        'adminPasswordUpdated': adminPasswordUpdated,
        'defaultEmployeePin': defaultEmployeePin,
        'syncGmailAccount': syncGmailAccount,
        'syncFolderPath': syncFolderPath,
        'logoPath': logoPath,
        'logoDataBase64': logoDataBase64,
        'adminThemeMode': adminThemeMode.name,
        'licenseToken': licenseToken,
        'lastVerifiedTimestamp': lastVerifiedTimestamp,
        'hardwareFingerprint': hardwareFingerprint,
        'autoCloudBackupEnabled': autoCloudBackupEnabled,
        'autoCloudBackupMinutes': autoCloudBackupMinutes,
        'autoCloudBackupOnChange': autoCloudBackupOnChange,
        'cloudProfileId': cloudProfileId,
        'cloudProfileLabel': cloudProfileLabel,
      };

  factory CompanySettings.fromJson(Map<String, dynamic> json) {
    final parsedPassword =
        json['adminPassword'] as String? ?? defaultAdminPassword;
    final hasUpdatedFlag = json.containsKey('adminPasswordUpdated');
    final parsedUpdated = hasUpdatedFlag
        ? (json['adminPasswordUpdated'] as bool? ?? false)
        : !HasibuSecurityService.verifyPassword(
            defaultAdminPassword,
            parsedPassword,
          );
    final rawLogoBase64 = (json['logoDataBase64'] as String?)?.trim();
    return CompanySettings(
      companyName: json['companyName'] as String? ?? defaultCompanyName,
      autoPollEnabled: json['autoPollEnabled'] as bool? ?? true,
      autoPollMinutes: json['autoPollMinutes'] as int? ?? 5,
      adminUsername: json['adminUsername'] as String? ?? 'admin',
      adminPassword: parsedPassword,
      adminPasswordUpdated: parsedUpdated,
      defaultEmployeePin: json['defaultEmployeePin'] as String? ?? '1234',
      syncGmailAccount: json['syncGmailAccount'] as String? ?? '',
      syncFolderPath: json['syncFolderPath'] as String? ?? '',
      logoPath: json['logoPath'] as String?,
      logoDataBase64:
          (rawLogoBase64 == null || rawLogoBase64.isEmpty) ? null : rawLogoBase64,
      adminThemeMode: HasibuThemeMode.fromName(json['adminThemeMode'] as String?),
      licenseToken: json['licenseToken'] as String? ?? '',
      lastVerifiedTimestamp:
          (json['lastVerifiedTimestamp'] as num?)?.toInt() ?? 0,
      hardwareFingerprint: json['hardwareFingerprint'] as String? ?? '',
      autoCloudBackupEnabled: json['autoCloudBackupEnabled'] as bool? ?? true,
      autoCloudBackupMinutes:
          (json['autoCloudBackupMinutes'] as num?)?.toInt() ?? 30,
      autoCloudBackupOnChange:
          json['autoCloudBackupOnChange'] as bool? ?? true,
      cloudProfileId:
          (json['cloudProfileId'] as String? ?? 'default').trim().isEmpty
              ? 'default'
              : (json['cloudProfileId'] as String).trim(),
      cloudProfileLabel:
          (json['cloudProfileLabel'] as String? ?? 'Ana İşletme Kasası')
                  .trim()
                  .isEmpty
              ? 'Ana İşletme Kasası'
              : (json['cloudProfileLabel'] as String).trim(),
    );
  }
}

@immutable
class Branch {
  final int id;
  final String code;
  final String name;
  final bool hasTerminal;
  final String? terminalIp;
  final int terminalPort;
  final int machineNo;
  final int terminalCommKey;
  final String qrSecret;
  final double latitude;
  final double longitude;
  final double geofenceRadiusMeters;

  const Branch({
    required this.id,
    required this.code,
    required this.name,
    required this.hasTerminal,
    this.terminalIp,
    this.terminalPort = 4370,
    this.machineNo = 1,
    this.terminalCommKey = HasibuSecurityService.defaultTenfeiCommKey,
    this.qrSecret = 'HSB-TOTP-SECRET-2026',
    required this.latitude,
    required this.longitude,
    this.geofenceRadiusMeters = 150.0,
  });

  Branch copyWith({
    int? id,
    String? code,
    String? name,
    String? terminalIp,
    int? terminalPort,
    int? machineNo,
    int? terminalCommKey,
    String? qrSecret,
    bool? hasTerminal,
    double? latitude,
    double? longitude,
    double? geofenceRadiusMeters,
  }) {
    return Branch(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      hasTerminal: hasTerminal ?? this.hasTerminal,
      terminalIp: terminalIp ?? this.terminalIp,
      terminalPort: terminalPort ?? this.terminalPort,
      machineNo: machineNo ?? this.machineNo,
      terminalCommKey: terminalCommKey ?? this.terminalCommKey,
      qrSecret: qrSecret ?? this.qrSecret,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      geofenceRadiusMeters: geofenceRadiusMeters ?? this.geofenceRadiusMeters,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'hasTerminal': hasTerminal,
        'terminalIp': terminalIp,
        'terminalPort': terminalPort,
        'machineNo': machineNo,
        'terminalCommKey': terminalCommKey,
        'qrSecret': qrSecret,
        'latitude': latitude,
        'longitude': longitude,
        'geofenceRadiusMeters': geofenceRadiusMeters,
      };

  factory Branch.fromJson(Map<String, dynamic> json) => Branch(
        id: json['id'] as int,
        code: json['code'] as String,
        name: json['name'] as String,
        hasTerminal: json['hasTerminal'] as bool? ?? false,
        terminalIp: json['terminalIp'] as String?,
        terminalPort: json['terminalPort'] as int? ?? 4370,
        machineNo: json['machineNo'] as int? ?? 1,
        terminalCommKey: (json['terminalCommKey'] as num?)?.toInt() ??
            HasibuSecurityService.defaultTenfeiCommKey,
        qrSecret: json['qrSecret'] as String? ?? 'HSB-TOTP-SECRET-2026',
        latitude: (json['latitude'] as num?)?.toDouble() ?? 37.1674,
        longitude: (json['longitude'] as num?)?.toDouble() ?? 38.7955,
        geofenceRadiusMeters:
            (json['geofenceRadiusMeters'] as num?)?.toDouble() ?? 150.0,
      );
}

@immutable
class Department {
  final int id;
  final String name;
  final int branchId;
  final bool isProductionLine;

  const Department({
    required this.id,
    required this.name,
    required this.branchId,
    this.isProductionLine = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'branchId': branchId,
        'isProductionLine': isProductionLine,
      };

  factory Department.fromJson(Map<String, dynamic> json) => Department(
        id: json['id'] as int,
        name: json['name'] as String,
        branchId: json['branchId'] as int,
        isProductionLine: json['isProductionLine'] as bool? ?? true,
      );
}

@immutable
class ShiftPlan {
  final int id;
  final String name;
  final String startTime; // HH:mm
  final String endTime; // HH:mm
  final int toleranceMinutes;
  final int breakMinutes;
  final int overtimeThresholdMinutes;
  final int roundingMinutes; // 0, 5, 15
  final List<int> weeklyOffDays; // ISO weekday: 1=Pzt .. 7=Paz

  const ShiftPlan({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    this.toleranceMinutes = 15,
    this.breakMinutes = 0,
    this.overtimeThresholdMinutes = 15,
    this.roundingMinutes = 0,
    this.weeklyOffDays = const <int>[],
  });

  static List<int> parseWeeklyOffDaysCsv(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const <int>[];
    final set = <int>{};
    for (final part in raw.split(',')) {
      final parsed = int.tryParse(part.trim());
      if (parsed != null && parsed >= 1 && parsed <= 7) {
        set.add(parsed);
      }
    }
    final list = set.toList()..sort();
    return List<int>.unmodifiable(list);
  }

  static String toWeeklyOffDaysCsv(Iterable<int> days) {
    final unique = days.where((d) => d >= 1 && d <= 7).toSet().toList()..sort();
    return unique.join(',');
  }

  bool get isNightShift {
    final sp = startTime.split(':');
    final ep = endTime.split(':');
    final sh = int.tryParse(sp.isNotEmpty ? sp[0] : '8') ?? 8;
    final sm = int.tryParse(sp.length > 1 ? sp[1] : '0') ?? 0;
    final eh = int.tryParse(ep.isNotEmpty ? ep[0] : '18') ?? 18;
    final em = int.tryParse(ep.length > 1 ? ep[1] : '0') ?? 0;
    return (eh * 60 + em) <= (sh * 60 + sm);
  }

  /// Gece vardiyası (örn. 19:00 - 07:00) dahil planlanan vardiya süresi (dakika).
  int get plannedDurationMinutes {
    final sp = startTime.split(':');
    final ep = endTime.split(':');
    final sh = int.tryParse(sp.isNotEmpty ? sp[0] : '8') ?? 8;
    final sm = int.tryParse(sp.length > 1 ? sp[1] : '0') ?? 0;
    final eh = int.tryParse(ep.isNotEmpty ? ep[0] : '18') ?? 18;
    final em = int.tryParse(ep.length > 1 ? ep[1] : '0') ?? 0;
    final startMins = sh * 60 + sm;
    final endMins = eh * 60 + em;
    if (endMins <= startMins) {
      return (24 * 60 - startMins) + endMins;
    }
    return endMins - startMins;
  }

  ShiftPlan copyWith({
    int? id,
    String? name,
    String? startTime,
    String? endTime,
    int? toleranceMinutes,
    int? breakMinutes,
    int? overtimeThresholdMinutes,
    int? roundingMinutes,
    List<int>? weeklyOffDays,
  }) {
    return ShiftPlan(
      id: id ?? this.id,
      name: name ?? this.name,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      toleranceMinutes: toleranceMinutes ?? this.toleranceMinutes,
      breakMinutes: breakMinutes ?? this.breakMinutes,
      overtimeThresholdMinutes:
          overtimeThresholdMinutes ?? this.overtimeThresholdMinutes,
      roundingMinutes: roundingMinutes ?? this.roundingMinutes,
      weeklyOffDays: weeklyOffDays ?? this.weeklyOffDays,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'startTime': startTime,
        'endTime': endTime,
        'toleranceMinutes': toleranceMinutes,
        'breakMinutes': breakMinutes,
        'overtimeThresholdMinutes': overtimeThresholdMinutes,
        'roundingMinutes': roundingMinutes,
        'weeklyOffDays': weeklyOffDays,
      };

  factory ShiftPlan.fromJson(Map<String, dynamic> json) {
    final rawDays = json['weeklyOffDays'];
    final List<int> parsedDays;
    if (rawDays is Iterable) {
      parsedDays = rawDays
          .map((e) => e is num ? e.toInt() : int.tryParse(e.toString()) ?? 0)
          .where((d) => d >= 1 && d <= 7)
          .toSet()
          .toList()
        ..sort();
    } else if (rawDays is String) {
      parsedDays = parseWeeklyOffDaysCsv(rawDays);
    } else {
      parsedDays = const <int>[];
    }
    return ShiftPlan(
      id: json['id'] as int,
      name: json['name'] as String,
      startTime: json['startTime'] as String? ?? '08:00',
      endTime: json['endTime'] as String? ?? '18:00',
      toleranceMinutes: (json['toleranceMinutes'] as num?)?.toInt() ?? 15,
      breakMinutes: (json['breakMinutes'] as num?)?.toInt() ?? 0,
      overtimeThresholdMinutes:
          (json['overtimeThresholdMinutes'] as num?)?.toInt() ?? 15,
      roundingMinutes: (json['roundingMinutes'] as num?)?.toInt() ?? 0,
      weeklyOffDays: List<int>.unmodifiable(parsedDays),
    );
  }
}

@immutable
class Employee {
  final int id;
  final String cardNo;
  final String fullName;
  final String title;
  final int departmentId;
  final int branchId;
  final int shiftId;
  final String hireDate; // YYYY-MM-DD
  final String? exitDate; // YYYY-MM-DD (null => Aktif personel)
  final bool sgkActive;
  final int annualLeaveEntitlement;
  final int usedAnnualLeave;
  final double? usedAnnualLeaveExact;
  final double kpiScore;
  final String password;
  final List<HasibuModule> allowedModules;
  final String? photoPath;
  final HasibuThemeMode themeMode;
  final String? nationalId;
  final String? phone;
  final String? email;
  final String? iban;
  final String? probationEndDate; // YYYY-MM-DD
  final int? weeklyOffDay; // ISO weekday 1..7

  const Employee({
    required this.id,
    required this.cardNo,
    required this.fullName,
    required this.title,
    required this.departmentId,
    required this.branchId,
    this.shiftId = 1,
    required this.hireDate,
    this.exitDate,
    this.sgkActive = true,
    this.annualLeaveEntitlement = 14,
    this.usedAnnualLeave = 0,
    this.usedAnnualLeaveExact,
    this.kpiScore = 92.0,
    this.password = '1234',
    this.allowedModules = const <HasibuModule>[HasibuModule.employeePortal],
    this.photoPath,
    this.themeMode = HasibuThemeMode.light,
    this.nationalId,
    this.phone,
    this.email,
    this.iban,
    this.probationEndDate,
    this.weeklyOffDay,
  });

  static DateTime? parseDateKey(String? raw) {
    if (raw == null) return null;
    final clean = raw.trim();
    if (clean.length < 10 || clean.startsWith('0000-00-00')) return null;
    final parsed = DateTime.tryParse(clean.substring(0, 10));
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  static String? normalizeDateKey(String? raw) {
    final dt = parseDateKey(raw);
    if (dt == null) return null;
    return '${dt.year.toString().padLeft(4, '0')}-'
        '${dt.month.toString().padLeft(2, '0')}-'
        '${dt.day.toString().padLeft(2, '0')}';
  }

  String? get normalizedExitDate => normalizeDateKey(exitDate);

  bool get hasExitDate => normalizedExitDate != null;

  bool isBeforeHireDate(String dateKey) {
    final target = parseDateKey(dateKey);
    final hire = parseDateKey(hireDate);
    if (target == null || hire == null) return false;
    return target.isBefore(hire);
  }

  bool isTerminatedOn(String dateKey, {bool inclusiveOfExitDay = true}) {
    final exit = parseDateKey(exitDate);
    if (exit == null) return false;
    final target = parseDateKey(dateKey);
    if (target == null) return true;
    return inclusiveOfExitDay ? !target.isBefore(exit) : target.isAfter(exit);
  }

  bool isSeparatedAt([DateTime? referenceDate]) {
    final exit = parseDateKey(exitDate);
    if (exit == null) return false;
    final rawRef = referenceDate ?? DateTime.now();
    final ref = DateTime(rawRef.year, rawRef.month, rawRef.day);
    return !exit.isAfter(ref);
  }

  bool get isSeparatedNow => isSeparatedAt();

  double get usedAnnualLeaveDays =>
      usedAnnualLeaveExact ?? usedAnnualLeave.toDouble();

  double get remainingAnnualLeaveDays =>
      (annualLeaveEntitlement - usedAnnualLeaveDays).clamp(0.0, 365.0);

  String get formattedRemainingAnnualLeave {
    final rem = remainingAnnualLeaveDays;
    if ((rem - rem.roundToDouble()).abs() < 0.01) {
      return rem.round().toString();
    }
    return rem.toStringAsFixed(1);
  }

  int get remainingAnnualLeave =>
      (annualLeaveEntitlement - usedAnnualLeave).clamp(0, 365);

  DateTime _cappedReferenceDate([DateTime? referenceDate]) {
    final rawRef = referenceDate ?? DateTime.now();
    final ref = DateTime(rawRef.year, rawRef.month, rawRef.day);
    final exit = parseDateKey(exitDate);
    if (exit != null && exit.isBefore(ref)) {
      return exit;
    }
    return ref;
  }

  /// 4857 sayılı İş Kanunu Md. 53 uyarınca kıdem yılı hesabı.
  int tenureYearsAt([DateTime? referenceDate]) {
    final ref = _cappedReferenceDate(referenceDate);
    final parsed = parseDateKey(hireDate);
    if (parsed == null || parsed.isAfter(ref)) return 0;
    int years = ref.year - parsed.year;
    if (ref.month < parsed.month ||
        (ref.month == parsed.month && ref.day < parsed.day)) {
      years--;
    }
    return years.clamp(0, 60);
  }

  String tenureSummaryAt([DateTime? referenceDate]) {
    final ref = _cappedReferenceDate(referenceDate);
    final hire = parseDateKey(hireDate);
    if (hire == null || hire.isAfter(ref)) return 'Yeni';
    int years = ref.year - hire.year;
    int months = ref.month - hire.month;
    if (ref.day < hire.day) {
      months--;
    }
    if (months < 0) {
      years--;
      months += 12;
    }
    if (years <= 0 && months <= 0) {
      final days = ref.difference(hire).inDays;
      return days <= 0 ? 'Yeni' : '$days Gün';
    }
    if (years <= 0) return '$months Ay';
    if (months <= 0) return '$years Yıl';
    return '$years Yıl $months Ay';
  }

  /// 4857 sayılı İş Kanunu Md. 53 uyarınca kıdeme göre asgari yıllık ücretli izin hakkı:
  /// 1-5 yıl (dahil): 14 gün | 5-15 yıl: 20 gün | 15 yıl ve üzeri: 26 gün.
  int get statutoryAnnualLeaveEntitlement {
    final yrs = tenureYearsAt();
    if (yrs >= 15) return 26;
    if (yrs > 5) return 20;
    return 14;
  }

  bool get hasStatutoryLeaveMismatch =>
      annualLeaveEntitlement < statutoryAnnualLeaveEntitlement;

  Employee copyWith({
    int? id,
    String? cardNo,
    String? fullName,
    String? title,
    int? departmentId,
    int? branchId,
    int? shiftId,
    String? hireDate,
    String? Function()? exitDate,
    bool? sgkActive,
    int? annualLeaveEntitlement,
    int? usedAnnualLeave,
    double? Function()? usedAnnualLeaveExact,
    double? kpiScore,
    String? password,
    List<HasibuModule>? allowedModules,
    String? Function()? photoPath,
    HasibuThemeMode? themeMode,
    String? Function()? nationalId,
    String? Function()? phone,
    String? Function()? email,
    String? Function()? iban,
    String? Function()? probationEndDate,
    int? Function()? weeklyOffDay,
  }) {
    return Employee(
      id: id ?? this.id,
      cardNo: cardNo ?? this.cardNo,
      fullName: fullName ?? this.fullName,
      title: title ?? this.title,
      departmentId: departmentId ?? this.departmentId,
      branchId: branchId ?? this.branchId,
      shiftId: shiftId ?? this.shiftId,
      hireDate: hireDate ?? this.hireDate,
      exitDate: exitDate != null ? exitDate() : this.exitDate,
      sgkActive: sgkActive ?? this.sgkActive,
      annualLeaveEntitlement:
          annualLeaveEntitlement ?? this.annualLeaveEntitlement,
      usedAnnualLeave: usedAnnualLeave ?? this.usedAnnualLeave,
      usedAnnualLeaveExact: usedAnnualLeaveExact != null
          ? usedAnnualLeaveExact()
          : this.usedAnnualLeaveExact,
      kpiScore: kpiScore ?? this.kpiScore,
      password: password ?? this.password,
      allowedModules: allowedModules ?? this.allowedModules,
      photoPath: photoPath != null ? photoPath() : this.photoPath,
      themeMode: themeMode ?? this.themeMode,
      nationalId: nationalId != null ? nationalId() : this.nationalId,
      phone: phone != null ? phone() : this.phone,
      email: email != null ? email() : this.email,
      iban: iban != null ? iban() : this.iban,
      probationEndDate: probationEndDate != null
          ? probationEndDate()
          : this.probationEndDate,
      weeklyOffDay: weeklyOffDay != null ? weeklyOffDay() : this.weeklyOffDay,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'cardNo': cardNo,
        'fullName': fullName,
        'title': title,
        'departmentId': departmentId,
        'branchId': branchId,
        'shiftId': shiftId,
        'hireDate': hireDate,
        'exitDate': normalizedExitDate,
        'sgkActive': sgkActive,
        'annualLeaveEntitlement': annualLeaveEntitlement,
        'usedAnnualLeave': usedAnnualLeave,
        'usedAnnualLeaveExact': usedAnnualLeaveDays,
        'kpiScore': kpiScore,
        'password': password,
        'allowedModules': HasibuModule.toCsv(allowedModules),
        'photoPath': photoPath,
        'themeMode': themeMode.name,
        'nationalId': nationalId,
        'phone': phone,
        'email': email,
        'iban': iban,
        'probationEndDate': normalizeDateKey(probationEndDate),
        'weeklyOffDay': weeklyOffDay,
      };

  factory Employee.fromJson(Map<String, dynamic> json) => Employee(
        id: json['id'] as int,
        cardNo: json['cardNo'] as String,
        fullName: json['fullName'] as String,
        title: json['title'] as String? ?? 'Personel',
        departmentId: json['departmentId'] as int,
        branchId: json['branchId'] as int,
        shiftId: json['shiftId'] as int? ?? 1,
        hireDate: json['hireDate'] as String? ?? '2024-01-01',
        exitDate: normalizeDateKey(json['exitDate'] as String?),
        sgkActive: json['sgkActive'] as bool? ?? true,
        annualLeaveEntitlement: json['annualLeaveEntitlement'] as int? ?? 14,
        usedAnnualLeave: json['usedAnnualLeave'] as int? ?? 0,
        usedAnnualLeaveExact:
            (json['usedAnnualLeaveExact'] as num?)?.toDouble(),
        kpiScore: (json['kpiScore'] as num?)?.toDouble() ?? 90.0,
        password: json['password'] as String? ?? '1234',
        allowedModules:
            HasibuModule.parseCsv(json['allowedModules'] as String?),
        photoPath: json['photoPath'] as String?,
        themeMode: HasibuThemeMode.fromName(json['themeMode'] as String?),
        nationalId: json['nationalId'] as String?,
        phone: json['phone'] as String?,
        email: json['email'] as String?,
        iban: json['iban'] as String?,
        probationEndDate: normalizeDateKey(json['probationEndDate'] as String?),
        weeklyOffDay: (json['weeklyOffDay'] as num?)?.toInt(),
      );
}

@immutable
class AttendanceLog {
  final String id;
  final String cardNo;
  final int branchId;
  final int deviceNo;
  final DateTime timestamp;
  final bool isCheckIn;
  final AttendanceSource source;
  final VerifyMethod verifyMethod;
  final String integrityHash;
  final bool isManipulated;
  final int timeChangeCount;
  final DateTime? originalTimestamp;

  const AttendanceLog({
    required this.id,
    required this.cardNo,
    required this.branchId,
    required this.deviceNo,
    required this.timestamp,
    required this.isCheckIn,
    required this.source,
    required this.verifyMethod,
    this.integrityHash = '',
    this.isManipulated = false,
    this.timeChangeCount = 0,
    this.originalTimestamp,
  });

  String get dateKey =>
      '${timestamp.year.toString().padLeft(4, '0')}-${timestamp.month.toString().padLeft(2, '0')}-${timestamp.day.toString().padLeft(2, '0')}';

  String get timeFormatted =>
      '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';

  String? get originalTimeFormatted {
    final orig = originalTimestamp;
    if (orig == null) return null;
    return '${orig.hour.toString().padLeft(2, '0')}:${orig.minute.toString().padLeft(2, '0')}';
  }

  /// [HW-03] Kaydın beklenen HMAC-SHA256 bütünlük özeti
  String get expectedIntegrityHash =>
      HasibuSecurityService.computeAttendanceIntegrityHash(
        cardNo: cardNo,
        timestamp: timestamp,
        isCheckIn: isCheckIn,
        verifyMethod: verifyMethod.name,
      );

  /// [HW-04] Veritabanındaki `integrityHash` ile hesaplanan HMAC-SHA256 eşleşiyor mu?
  bool get isIntegrityValid =>
      integrityHash.isEmpty ||
      HasibuSecurityService.verifyAttendanceIntegrity(
        cardNo: cardNo,
        timestamp: timestamp,
        isCheckIn: isCheckIn,
        verifyMethod: verifyMethod.name,
        storedHash: integrityHash,
      );

  bool get isTampered => !isIntegrityValid || isManipulated;

  String get manipulationReasonLabel {
    if (!isIntegrityValid) {
      return 'Veritabanı bütünlük (HMAC-SHA256) uyumsuzluğu';
    }
    if (isManipulated) {
      final origFmt = originalTimeFormatted;
      final suffix = origFmt != null ? ' ($origFmt → $timeFormatted)' : '';
      if (source == AttendanceSource.manual) {
        return 'Elle eklenen saat tekrar değiştirildi$suffix';
      }
      return '${verifyMethod.label} okutma saati değiştirildi$suffix';
    }
    return '';
  }

  static bool isSameMinute(DateTime a, DateTime b) =>
      a.year == b.year &&
      a.month == b.month &&
      a.day == b.day &&
      a.hour == b.hour &&
      a.minute == b.minute;

  /// Elle ekleme / düzenleme işlemlerinde manipülasyon kurallarını uygular:
  /// - Elle eklenen kaydın saati sonradan değiştirilirse `isManipulated = true`.
  /// - Cihaz veya mobil okutma kaydının saati değiştirilirse `isManipulated = true`.
  /// - Saat/dakika değişmediyse manipülasyon sayılmaz ve orijinal saniye korunur.
  static AttendanceLog resolveEditedLog({
    required String id,
    required String cardNo,
    required int branchId,
    int deviceNo = 1,
    required DateTime timestamp,
    required bool isCheckIn,
    required AttendanceSource source,
    required VerifyMethod verifyMethod,
    AttendanceLog? existing,
    AttendanceLog? replacedPriorLog,
    String integrityHash = '',
  }) {
    if (existing != null) {
      final timeChanged = !isSameMinute(existing.timestamp, timestamp);
      final effectiveTimestamp = timeChanged ? timestamp : existing.timestamp;
      final nextChangeCount =
          timeChanged ? existing.timeChangeCount + 1 : existing.timeChangeCount;
      final nextOriginalTimestamp = timeChanged
          ? (existing.originalTimestamp ?? existing.timestamp)
          : existing.originalTimestamp;
      final nextIsManipulated = existing.isManipulated || timeChanged;
      return AttendanceLog(
        id: id,
        cardNo: cardNo,
        branchId: branchId,
        deviceNo: existing.deviceNo,
        timestamp: effectiveTimestamp,
        isCheckIn: isCheckIn,
        source: existing.source,
        verifyMethod: existing.verifyMethod,
        integrityHash: integrityHash,
        isManipulated: nextIsManipulated,
        timeChangeCount: nextChangeCount,
        originalTimestamp: nextOriginalTimestamp,
      );
    }

    if (replacedPriorLog != null) {
      final timeChanged = !isSameMinute(replacedPriorLog.timestamp, timestamp);
      if (timeChanged) {
        return AttendanceLog(
          id: id,
          cardNo: cardNo,
          branchId: branchId,
          deviceNo: replacedPriorLog.deviceNo,
          timestamp: timestamp,
          isCheckIn: isCheckIn,
          source: replacedPriorLog.source,
          verifyMethod: replacedPriorLog.verifyMethod,
          integrityHash: integrityHash,
          isManipulated: true,
          timeChangeCount: replacedPriorLog.timeChangeCount + 1,
          originalTimestamp:
              replacedPriorLog.originalTimestamp ?? replacedPriorLog.timestamp,
        );
      }
      return AttendanceLog(
        id: id,
        cardNo: cardNo,
        branchId: branchId,
        deviceNo: replacedPriorLog.deviceNo,
        timestamp: replacedPriorLog.timestamp,
        isCheckIn: isCheckIn,
        source: replacedPriorLog.source,
        verifyMethod: replacedPriorLog.verifyMethod,
        integrityHash: integrityHash,
        isManipulated: replacedPriorLog.isManipulated,
        timeChangeCount: replacedPriorLog.timeChangeCount,
        originalTimestamp: replacedPriorLog.originalTimestamp,
      );
    }

    return AttendanceLog(
      id: id,
      cardNo: cardNo,
      branchId: branchId,
      deviceNo: deviceNo,
      timestamp: timestamp,
      isCheckIn: isCheckIn,
      source: source,
      verifyMethod: verifyMethod,
      integrityHash: integrityHash,
      isManipulated: false,
      timeChangeCount: 0,
      originalTimestamp: null,
    );
  }

  AttendanceLog copyWith({
    String? id,
    String? cardNo,
    int? branchId,
    int? deviceNo,
    DateTime? timestamp,
    bool? isCheckIn,
    AttendanceSource? source,
    VerifyMethod? verifyMethod,
    String? integrityHash,
    bool? isManipulated,
    int? timeChangeCount,
    DateTime? Function()? originalTimestamp,
  }) {
    return AttendanceLog(
      id: id ?? this.id,
      cardNo: cardNo ?? this.cardNo,
      branchId: branchId ?? this.branchId,
      deviceNo: deviceNo ?? this.deviceNo,
      timestamp: timestamp ?? this.timestamp,
      isCheckIn: isCheckIn ?? this.isCheckIn,
      source: source ?? this.source,
      verifyMethod: verifyMethod ?? this.verifyMethod,
      integrityHash: integrityHash ?? this.integrityHash,
      isManipulated: isManipulated ?? this.isManipulated,
      timeChangeCount: timeChangeCount ?? this.timeChangeCount,
      originalTimestamp: originalTimestamp != null
          ? originalTimestamp()
          : this.originalTimestamp,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'cardNo': cardNo,
        'branchId': branchId,
        'deviceNo': deviceNo,
        'timestamp': timestamp.toIso8601String(),
        'isCheckIn': isCheckIn,
        'source': source.name,
        'verifyMethod': verifyMethod.name,
        'integrityHash': integrityHash.isEmpty
            ? expectedIntegrityHash
            : integrityHash,
        'isManipulated': isManipulated,
        'timeChangeCount': timeChangeCount,
        'originalTimestamp': originalTimestamp?.toIso8601String(),
      };

  factory AttendanceLog.fromJson(Map<String, dynamic> json) {
    final rawOrig = json['originalTimestamp'] as String?;
    return AttendanceLog(
      id: json['id'] as String,
      cardNo: json['cardNo'] as String,
      branchId: json['branchId'] as int? ?? 1,
      deviceNo: json['deviceNo'] as int? ?? 1,
      timestamp: DateTime.parse(json['timestamp'] as String),
      isCheckIn: json['isCheckIn'] as bool? ?? true,
      source: AttendanceSource.values.firstWhere(
        (e) => e.name == json['source'],
        orElse: () => AttendanceSource.tenfeiD35,
      ),
      verifyMethod: VerifyMethod.values.firstWhere(
        (e) => e.name == json['verifyMethod'],
        orElse: () => VerifyMethod.face,
      ),
      integrityHash: json['integrityHash'] as String? ?? '',
      isManipulated: json['isManipulated'] as bool? ?? false,
      timeChangeCount: (json['timeChangeCount'] as num?)?.toInt() ?? 0,
      originalTimestamp:
          rawOrig != null && rawOrig.trim().isNotEmpty
              ? DateTime.tryParse(rawOrig)
              : null,
    );
  }
}

@immutable
class LeaveRecord {
  final String id;
  final int employeeId;
  final String date; // YYYY-MM-DD
  final LeaveType leaveType;
  final String note;
  final bool isHalfDay;
  final double? durationHours;
  final String? startTime; // HH:mm
  final String? endTime; // HH:mm

  const LeaveRecord({
    required this.id,
    required this.employeeId,
    required this.date,
    required this.leaveType,
    required this.note,
    this.isHalfDay = false,
    this.durationHours,
    this.startTime,
    this.endTime,
  });

  double get effectiveLeaveDays {
    if (isHalfDay) return 0.5;
    if (durationHours != null && durationHours! > 0 && durationHours! < 8) {
      return (durationHours! / 8.0).clamp(0.05, 1.0);
    }
    return 1.0;
  }

  String get formattedScopeLabel {
    if (isHalfDay) return 'Yarım Gün';
    if (durationHours != null && durationHours! > 0) {
      final hStr = durationHours! == durationHours!.roundToDouble()
          ? durationHours!.round().toString()
          : durationHours!.toStringAsFixed(1);
      if ((startTime ?? '').isNotEmpty && (endTime ?? '').isNotEmpty) {
        return '$hStr saat ($startTime-$endTime)';
      }
      return '$hStr saat';
    }
    return 'Tam Gün';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'date': date,
        'leaveType': leaveType.code,
        'note': note,
        'isHalfDay': isHalfDay,
        'durationHours': durationHours,
        'startTime': startTime,
        'endTime': endTime,
      };

  factory LeaveRecord.fromJson(Map<String, dynamic> json) => LeaveRecord(
        id: json['id'] as String,
        employeeId: json['employeeId'] as int,
        date: json['date'] as String,
        leaveType: LeaveType.fromCode(json['leaveType'] as int? ?? 5),
        note: json['note'] as String? ?? '',
        isHalfDay: json['isHalfDay'] as bool? ?? false,
        durationHours: (json['durationHours'] as num?)?.toDouble(),
        startTime: json['startTime'] as String?,
        endTime: json['endTime'] as String?,
      );
}

enum PdksAnomalyFilter {
  all('Tüm Kadro'),
  missingCheckOut('Eksik Çıkış (Tek Okuma)'),
  overtime('Fazla Mesai (+Mesai)'),
  earlyLeave('Erken Çıkış'),
  missingDocs('Eksik Özlük Evrakı');

  final String label;
  const PdksAnomalyFilter(this.label);
}

@immutable
class EmployeeDailyStatus {
  final Employee employee;
  final Department department;
  final Branch branch;
  final ShiftPlan shift;
  final DailyAttendanceState state;
  final AttendanceLog? firstCheckIn;
  final AttendanceLog? lastCheckOut;
  final List<AttendanceLog> allLogsOfDay;
  final LeaveRecord? leaveRecord;
  final PublicHoliday? publicHoliday;
  final int lateMinutes;
  final int workedMinutes;
  final int breakDeductedMinutes;
  final int overtimeMinutes;
  final int earlyLeaveMinutes;
  final bool hasMissingCheckOut;
  final int duplicateScansFiltered;
  final bool isHolidayWork;
  final bool isWeeklyOffWork;

  const EmployeeDailyStatus({
    required this.employee,
    required this.department,
    required this.branch,
    required this.shift,
    required this.state,
    this.firstCheckIn,
    this.lastCheckOut,
    this.allLogsOfDay = const <AttendanceLog>[],
    this.leaveRecord,
    this.publicHoliday,
    this.lateMinutes = 0,
    this.workedMinutes = 0,
    this.breakDeductedMinutes = 0,
    this.overtimeMinutes = 0,
    this.earlyLeaveMinutes = 0,
    this.hasMissingCheckOut = false,
    this.duplicateScansFiltered = 0,
    this.isHolidayWork = false,
    this.isWeeklyOffWork = false,
  });

  String get workedDurationFormatted {
    if (workedMinutes <= 0) return '-';
    final h = workedMinutes ~/ 60;
    final m = workedMinutes % 60;
    return m > 0 ? '${h}s ${m}dk' : '${h}s';
  }

  bool get hasManipulatedLog =>
      (firstCheckIn?.isTampered ?? false) ||
      (lastCheckOut?.isTampered ?? false);
}

enum PersonnelDocumentCategory {
  kimlikFotokopisi('Kimlik Fotokopisi / Nüfus Cüzdanı', true),
  sgkIseGirisBildirgesi('SGK İşe Giriş Bildirgesi', true),
  adliSicilKaydi('Adli Sicil / Sabıka Kaydı', true),
  saglikRaporu('İşe Giriş Sağlık Raporu', true),
  ikametgahBelgesi('İkametgah / Yerleşim Yeri Belgesi', true),
  isSozlesmesi('Belirsiz Süreli İş Sözleşmesi & KVKK', true),
  kvkkBiyometrikRiza('KVKK Biyometrik Yüz Tanıma Açık Rıza', false),
  diplomaSertifika('Diploma / Ustalık & Hijyen Belgesi', false),
  digerEvrak('Diğer Resmi Evrak / Tutanak', false);

  final String label;
  final bool isMandatory;
  const PersonnelDocumentCategory(this.label, this.isMandatory);

  static PersonnelDocumentCategory fromName(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return PersonnelDocumentCategory.digerEvrak;
    }
    for (final c in PersonnelDocumentCategory.values) {
      if (c.name == raw.trim()) return c;
    }
    return PersonnelDocumentCategory.digerEvrak;
  }
}

@immutable
class PersonnelDocument {
  final String id;
  final int employeeId;
  final PersonnelDocumentCategory category;
  final String title;
  final String filePath; // Dijital kopya dosya yolu (.pdf, .jpg, .png vb.)
  final String uploadDate; // YYYY-MM-DD
  final String notes;
  final String? expiryDate; // YYYY-MM-DD (İSG, Sağlık Raporu vb. süreli belgeler)

  const PersonnelDocument({
    required this.id,
    required this.employeeId,
    required this.category,
    required this.title,
    required this.filePath,
    required this.uploadDate,
    this.notes = '',
    this.expiryDate,
  });

  String? get normalizedExpiryDate => Employee.normalizeDateKey(expiryDate);

  int? daysUntilExpiryAt([DateTime? referenceDate]) {
    final exp = Employee.parseDateKey(expiryDate);
    if (exp == null) return null;
    final raw = referenceDate ?? DateTime.now();
    final ref = DateTime(raw.year, raw.month, raw.day);
    return exp.difference(ref).inDays;
  }

  bool isExpiredAt([DateTime? referenceDate]) {
    final days = daysUntilExpiryAt(referenceDate);
    return days != null && days < 0;
  }

  bool isExpiringSoonAt({DateTime? referenceDate, int withinDays = 30}) {
    final days = daysUntilExpiryAt(referenceDate);
    return days != null && days >= 0 && days <= withinDays;
  }

  PersonnelDocument copyWith({
    String? id,
    int? employeeId,
    PersonnelDocumentCategory? category,
    String? title,
    String? filePath,
    String? uploadDate,
    String? notes,
    String? Function()? expiryDate,
  }) {
    return PersonnelDocument(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      category: category ?? this.category,
      title: title ?? this.title,
      filePath: filePath ?? this.filePath,
      uploadDate: uploadDate ?? this.uploadDate,
      notes: notes ?? this.notes,
      expiryDate: expiryDate != null ? expiryDate() : this.expiryDate,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'category': category.name,
        'title': title,
        'filePath': filePath,
        'uploadDate': uploadDate,
        'notes': notes,
        'expiryDate': normalizedExpiryDate,
      };

  factory PersonnelDocument.fromJson(Map<String, dynamic> json) =>
      PersonnelDocument(
        id: json['id'] as String,
        employeeId: json['employeeId'] as int,
        category:
            PersonnelDocumentCategory.fromName(json['category'] as String?),
        title: json['title'] as String? ?? 'Resmi Evrak',
        filePath: json['filePath'] as String? ?? '',
        uploadDate: json['uploadDate'] as String? ?? '2026-10-20',
        notes: json['notes'] as String? ?? '',
        expiryDate: Employee.normalizeDateKey(json['expiryDate'] as String?),
      );
}

@immutable
class EmployeeHistoryDayEntry {
  final String dateKey; // YYYY-MM-DD
  final DailyAttendanceState state;
  final AttendanceLog? firstCheckIn;
  final AttendanceLog? lastCheckOut;
  final List<AttendanceLog> allLogs;
  final LeaveRecord? leaveRecord;
  final PublicHoliday? publicHoliday;
  final int lateMinutes;
  final int workedMinutes;
  final int breakDeductedMinutes;
  final int overtimeMinutes;
  final int earlyLeaveMinutes;
  final bool hasMissingCheckOut;
  final bool isHolidayWork;
  final bool isWeeklyOffWork;

  const EmployeeHistoryDayEntry({
    required this.dateKey,
    required this.state,
    this.firstCheckIn,
    this.lastCheckOut,
    this.allLogs = const <AttendanceLog>[],
    this.leaveRecord,
    this.publicHoliday,
    this.lateMinutes = 0,
    this.workedMinutes = 0,
    this.breakDeductedMinutes = 0,
    this.overtimeMinutes = 0,
    this.earlyLeaveMinutes = 0,
    this.hasMissingCheckOut = false,
    this.isHolidayWork = false,
    this.isWeeklyOffWork = false,
  });

  String get workedDurationFormatted {
    if (workedMinutes <= 0) return '-';
    final h = workedMinutes ~/ 60;
    final m = workedMinutes % 60;
    return m > 0 ? '${h}s ${m}dk' : '${h}s';
  }

  bool get hasManipulatedLog =>
      (firstCheckIn?.isTampered ?? false) ||
      (lastCheckOut?.isTampered ?? false);
}

enum HrRequestType {
  annualLeave('Yıllık / Mazeret İzni Talebi'),
  missingPunchCorrection('Unutulan Giriş/Çıkış Bildirimi'),
  overtimeApproval('Fazla Mesai Onay Talebi'),
  advancePayment('Maaş Avans / Özlük Talebi');

  final String label;
  const HrRequestType(this.label);

  static HrRequestType fromName(String? raw) {
    if (raw == null || raw.trim().isEmpty) return HrRequestType.annualLeave;
    for (final t in HrRequestType.values) {
      if (t.name == raw.trim()) return t;
    }
    return HrRequestType.annualLeave;
  }
}

enum HrRequestStatus {
  pending('Onay Bekliyor'),
  approved('İK Onayladı'),
  rejected('Reddedildi');

  final String label;
  const HrRequestStatus(this.label);

  static HrRequestStatus fromName(String? raw) {
    if (raw == null || raw.trim().isEmpty) return HrRequestStatus.pending;
    for (final s in HrRequestStatus.values) {
      if (s.name == raw.trim()) return s;
    }
    return HrRequestStatus.pending;
  }
}

@immutable
class HrRequest {
  final String id;
  final int employeeId;
  final String employeeCardNo;
  final String employeeName;
  final HrRequestType type;
  final HrRequestStatus status;
  final String targetDate; // YYYY-MM-DD
  final String? endDate; // YYYY-MM-DD (çok günlü izin için)
  final String? requestedTime; // HH:mm (unutulan giriş/çıkış saati)
  final bool isCheckInCorrection;
  final int overtimeMinutes;
  final LeaveType leaveType;
  final String reason;
  final String createdAt; // YYYY-MM-DD HH:mm
  final String? reviewerNote;

  const HrRequest({
    required this.id,
    required this.employeeId,
    required this.employeeCardNo,
    required this.employeeName,
    required this.type,
    this.status = HrRequestStatus.pending,
    required this.targetDate,
    this.endDate,
    this.requestedTime,
    this.isCheckInCorrection = false,
    this.overtimeMinutes = 0,
    this.leaveType = LeaveType.yillikIzin,
    required this.reason,
    required this.createdAt,
    this.reviewerNote,
  });

  HrRequest copyWith({
    String? id,
    int? employeeId,
    String? employeeCardNo,
    String? employeeName,
    HrRequestType? type,
    HrRequestStatus? status,
    String? targetDate,
    String? Function()? endDate,
    String? Function()? requestedTime,
    bool? isCheckInCorrection,
    int? overtimeMinutes,
    LeaveType? leaveType,
    String? reason,
    String? createdAt,
    String? Function()? reviewerNote,
  }) {
    return HrRequest(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      employeeCardNo: employeeCardNo ?? this.employeeCardNo,
      employeeName: employeeName ?? this.employeeName,
      type: type ?? this.type,
      status: status ?? this.status,
      targetDate: targetDate ?? this.targetDate,
      endDate: endDate != null ? endDate() : this.endDate,
      requestedTime:
          requestedTime != null ? requestedTime() : this.requestedTime,
      isCheckInCorrection: isCheckInCorrection ?? this.isCheckInCorrection,
      overtimeMinutes: overtimeMinutes ?? this.overtimeMinutes,
      leaveType: leaveType ?? this.leaveType,
      reason: reason ?? this.reason,
      createdAt: createdAt ?? this.createdAt,
      reviewerNote: reviewerNote != null ? reviewerNote() : this.reviewerNote,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'employeeCardNo': employeeCardNo,
        'employeeName': employeeName,
        'type': type.name,
        'status': status.name,
        'targetDate': targetDate,
        'endDate': endDate,
        'requestedTime': requestedTime,
        'isCheckInCorrection': isCheckInCorrection,
        'overtimeMinutes': overtimeMinutes,
        'leaveTypeCode': leaveType.code,
        'reason': reason,
        'createdAt': createdAt,
        'reviewerNote': reviewerNote,
      };

  factory HrRequest.fromJson(Map<String, dynamic> json) => HrRequest(
        id: json['id'] as String,
        employeeId: json['employeeId'] as int? ?? 0,
        employeeCardNo: json['employeeCardNo'] as String? ?? '00000',
        employeeName: json['employeeName'] as String? ?? 'Personel',
        type: HrRequestType.fromName(json['type'] as String?),
        status: HrRequestStatus.fromName(json['status'] as String?),
        targetDate: json['targetDate'] as String? ?? '2026-10-20',
        endDate: json['endDate'] as String?,
        requestedTime: json['requestedTime'] as String?,
        isCheckInCorrection: json['isCheckInCorrection'] as bool? ?? false,
        overtimeMinutes: json['overtimeMinutes'] as int? ?? 0,
        leaveType: LeaveType.fromCode(json['leaveTypeCode'] as int? ?? 5),
        reason: json['reason'] as String? ?? '',
        createdAt: json['createdAt'] as String? ?? '2026-10-20 08:30',
        reviewerNote: json['reviewerNote'] as String?,
      );
}

/// [AUD-01] Silinemez Denetim İzi (`audit_logs`) Modeli
@immutable
class AuditLogEntry {
  final String id;
  final String actorEmployeeId;
  final String actionType;
  final String targetRecordId;
  final String oldValue;
  final String newValue;
  final DateTime timestamp;
  final String hash;

  const AuditLogEntry({
    required this.id,
    required this.actorEmployeeId,
    required this.actionType,
    required this.targetRecordId,
    required this.oldValue,
    required this.newValue,
    required this.timestamp,
    required this.hash,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'actorEmployeeId': actorEmployeeId,
        'actionType': actionType,
        'targetRecordId': targetRecordId,
        'oldValue': oldValue,
        'newValue': newValue,
        'timestamp': timestamp.toIso8601String(),
        'hash': hash,
      };

  factory AuditLogEntry.fromJson(Map<String, dynamic> json) => AuditLogEntry(
        id: json['id'] as String? ?? '',
        actorEmployeeId: json['actorEmployeeId'] as String? ?? 'admin',
        actionType: json['actionType'] as String? ?? '',
        targetRecordId: json['targetRecordId'] as String? ?? '',
        oldValue: json['oldValue'] as String? ?? '',
        newValue: json['newValue'] as String? ?? '',
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
            DateTime.now(),
        hash: json['hash'] as String? ?? '',
      );
}

/// Çok günlü Devam / Devamsızlık raporu hazır dönem seçenekleri
enum AttendanceReportPreset {
  today('Bugün', 1),
  last7Days('Son 7 Gün', 7),
  thisMonth('Bu Ay', 30),
  custom('Özel Aralık', 0);

  final String label;
  final int days;
  const AttendanceReportPreset(this.label, this.days);
}

/// Tarih aralığı bazında personel devam, geç kalma, izin, rapor ve devamsızlık özeti
@immutable
class EmployeeAttendancePeriodSummary {
  final Employee employee;
  final Department department;
  final Branch branch;
  final ShiftPlan shift;
  final int totalDays;
  final int presentDays;
  final int onTimeDays;
  final int lateDays;
  final int totalLateMinutes;
  final int absentDays;
  final int onLeaveDays;
  final int sickReportDays;
  final int missingCheckOutDays;
  final int totalWorkedMinutes;
  final int totalOvertimeMinutes;
  final int totalEarlyLeaveMinutes;
  final List<String> absentDateKeys;

  const EmployeeAttendancePeriodSummary({
    required this.employee,
    required this.department,
    required this.branch,
    required this.shift,
    required this.totalDays,
    required this.presentDays,
    required this.onTimeDays,
    required this.lateDays,
    required this.totalLateMinutes,
    required this.absentDays,
    required this.onLeaveDays,
    required this.sickReportDays,
    required this.missingCheckOutDays,
    required this.totalWorkedMinutes,
    required this.totalOvertimeMinutes,
    required this.totalEarlyLeaveMinutes,
    required this.absentDateKeys,
  });

  double get attendanceRatePercent => totalDays <= 0
      ? 0.0
      : ((presentDays + onLeaveDays) / totalDays) * 100.0;
}

enum PdksAlertSeverity {
  critical('Kritik'),
  warning('Uyarı'),
  info('Bilgi');

  final String label;
  const PdksAlertSeverity(this.label);
}

enum PdksAlertCategory {
  consecutiveAbsence('Ardışık Devamsızlık (4857 Md. 25/II-g)'),
  documentExpiry('Süreli Özlük Evrakı'),
  probationEnding('Deneme Süresi Bitişi'),
  missingCheckOut('Eksik Çıkış Kaydı'),
  nightShiftLimitExceeded('Gece 7,5 Saat Sınırı (4857 Md. 69)'),
  weeklyOvertimeLimit('Haftalık 45 Saat / FM Uyarısı (4857 Md. 41)');

  final String label;
  const PdksAlertCategory(this.label);
}

@immutable
class ShiftAssignment {
  final String id;
  final int employeeId;
  final int shiftId;
  final String validFrom; // YYYY-MM-DD
  final String? validTo; // YYYY-MM-DD
  final String note;

  const ShiftAssignment({
    required this.id,
    required this.employeeId,
    required this.shiftId,
    required this.validFrom,
    this.validTo,
    this.note = '',
  });

  bool appliesTo(String dateKey) {
    final fromNorm = Employee.normalizeDateKey(validFrom);
    if (fromNorm == null) return false;
    if (dateKey.compareTo(fromNorm) < 0) return false;
    final toNorm = Employee.normalizeDateKey(validTo);
    if (toNorm != null && dateKey.compareTo(toNorm) > 0) return false;
    return true;
  }

  ShiftAssignment copyWith({
    String? id,
    int? employeeId,
    int? shiftId,
    String? validFrom,
    String? Function()? validTo,
    String? note,
  }) {
    return ShiftAssignment(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      shiftId: shiftId ?? this.shiftId,
      validFrom: validFrom ?? this.validFrom,
      validTo: validTo != null ? validTo() : this.validTo,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'shiftId': shiftId,
        'validFrom': Employee.normalizeDateKey(validFrom) ?? validFrom,
        'validTo': Employee.normalizeDateKey(validTo),
        'note': note,
      };

  factory ShiftAssignment.fromJson(Map<String, dynamic> json) =>
      ShiftAssignment(
        id: json['id'] as String? ?? '',
        employeeId: (json['employeeId'] as num?)?.toInt() ?? 0,
        shiftId: (json['shiftId'] as num?)?.toInt() ?? 1,
        validFrom: Employee.normalizeDateKey(json['validFrom'] as String?) ??
            '2026-01-01',
        validTo: Employee.normalizeDateKey(json['validTo'] as String?),
        note: json['note'] as String? ?? '',
      );
}

@immutable
class PdksProactiveAlert {
  final String id;
  final PdksAlertCategory category;
  final PdksAlertSeverity severity;
  final int employeeId;
  final String employeeCardNo;
  final String employeeName;
  final String title;
  final String detail;
  final String dateKey;

  const PdksProactiveAlert({
    required this.id,
    required this.category,
    required this.severity,
    required this.employeeId,
    required this.employeeCardNo,
    required this.employeeName,
    required this.title,
    required this.detail,
    required this.dateKey,
  });
}

@immutable
class MonthlyPuantajDayCell {
  final int day;
  final String dateKey;
  final String code; // X, G, FM, HT, BM, İ, R, T, B, D, -
  final DailyAttendanceState state;
  final int workedMinutes;
  final int lateMinutes;
  final int overtimeMinutes;
  final bool isHolidayWork;
  final bool isWeeklyOffWork;

  const MonthlyPuantajDayCell({
    required this.day,
    required this.dateKey,
    required this.code,
    required this.state,
    this.workedMinutes = 0,
    this.lateMinutes = 0,
    this.overtimeMinutes = 0,
    this.isHolidayWork = false,
    this.isWeeklyOffWork = false,
  });
}

@immutable
class MonthlyPuantajRow {
  final Employee employee;
  final Branch branch;
  final Department department;
  final ShiftPlan shift;
  final int year;
  final int month;
  final List<MonthlyPuantajDayCell> cells;
  final int workedDays;
  final int lateDays;
  final int absentDays;
  final int leaveDays;
  final int sickDays;
  final int offAndHolidayDays;
  final int totalWorkedMinutes;
  final int totalLateMinutes;
  final int totalOvertimeMinutes;

  const MonthlyPuantajRow({
    required this.employee,
    required this.branch,
    required this.department,
    required this.shift,
    required this.year,
    required this.month,
    required this.cells,
    required this.workedDays,
    required this.lateDays,
    required this.absentDays,
    required this.leaveDays,
    required this.sickDays,
    required this.offAndHolidayDays,
    required this.totalWorkedMinutes,
    required this.totalLateMinutes,
    required this.totalOvertimeMinutes,
  });
}




