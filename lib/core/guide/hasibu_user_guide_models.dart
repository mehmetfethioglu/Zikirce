import 'package:flutter/foundation.dart';

/// Hasibu sayfaları ve alt ayar ekranları için sabit kullanım kılavuzu kimlikleri.
abstract final class HasibuGuideTopicId {
  static const String livePdks = 'live_pdks';
  static const String attendanceReport = 'attendance_report';
  static const String monthlyPuantaj = 'monthly_puantaj';
  static const String leavesReports = 'leaves_reports';
  static const String attendanceCorrection = 'attendance_correction';
  static const String hrRequests = 'hr_requests';
  static const String faceTerminals = 'face_terminals';
  static const String kioskMode = 'kiosk_mode';
  static const String branchQrGps = 'branch_qr_gps';
  static const String employeePortal = 'employee_portal';
  static const String employeesMgmt = 'employees_mgmt';
  static const String shiftsSettings = 'shifts_settings';
  static const String companyBranches = 'company_branches';
  static const String settingsAppearance = 'settings_appearance';
  static const String settingsCompany = 'settings_company';
  static const String settingsSecurity = 'settings_security';
  static const String settingsCloud = 'settings_cloud';
  static const String settingsBranches = 'settings_branches';
  static const String settingsAbout = 'settings_about';
  static const String login = 'login';

  static const List<String> allIds = <String>[
    livePdks,
    attendanceReport,
    monthlyPuantaj,
    leavesReports,
    attendanceCorrection,
    hrRequests,
    faceTerminals,
    kioskMode,
    branchQrGps,
    employeePortal,
    employeesMgmt,
    shiftsSettings,
    companyBranches,
    settingsAppearance,
    settingsCompany,
    settingsSecurity,
    settingsCloud,
    settingsBranches,
    settingsAbout,
    login,
  ];
}

/// Kılavuz bölümlerinin sol dizindeki gruplanma kategorileri.
enum HasibuGuideCategory {
  pdks('Personel & PDKS'),
  portal('Personel Portalı'),
  management('Yönetim & Ayarlar'),
  general('Giriş & Genel');

  final String label;
  const HasibuGuideCategory(this.label);
}

/// İlgili sayfa için YouTube eğitim videosu bağlantısı.
///
/// İleride yeni video eklendiğinde yalnızca ilgili registry kaydındaki
/// `youtubeVideos` listesine yeni bir `HasibuGuideVideoLink` eklemek yeterlidir.
@immutable
class HasibuGuideVideoLink {
  final String title;
  final String url;
  final String? durationLabel;

  const HasibuGuideVideoLink({
    required this.title,
    required this.url,
    this.durationLabel,
  });
}

/// Tek bir Hasibu ekranının yapılandırılmış kullanım kılavuzu kaydı.
@immutable
class HasibuUserGuideSection {
  final String id;
  final HasibuGuideCategory category;
  final String title;
  final String shortSummary;
  final List<String> whatIsHere;
  final String purpose;
  final List<String> howToUseSteps;
  final List<String> tips;
  final List<HasibuGuideVideoLink> youtubeVideos;

  const HasibuUserGuideSection({
    required this.id,
    required this.category,
    required this.title,
    required this.shortSummary,
    required this.whatIsHere,
    required this.purpose,
    required this.howToUseSteps,
    this.tips = const <String>[],
    this.youtubeVideos = const <HasibuGuideVideoLink>[],
  });

  bool get hasVideos => youtubeVideos.isNotEmpty;
}
