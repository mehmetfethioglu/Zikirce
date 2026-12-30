import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/zikirce_share_branding.dart';
import '../utils/share_utils.dart';

/// Harici mağaza bağlantısını açan minimal arayüz (DIP/ISP).
abstract interface class StoreLinkLauncher {
  Future<bool> launchExternal(Uri uri);
}

/// Metin tabanlı paylaşım sayfasını açan minimal arayüz (DIP/ISP).
abstract interface class ShareLauncher {
  Future<void> shareText(
    String text, {
    String? subject,
    BuildContext? context,
  });
}

/// Gerçek `url_launcher` adaptörü.
class UrlStoreLinkLauncher implements StoreLinkLauncher {
  const UrlStoreLinkLauncher();

  @override
  Future<bool> launchExternal(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('[UrlStoreLinkLauncher] launch failed: $e');
      return false;
    }
  }
}

/// Gerçek `ShareUtils` (iOS/iPadOS güvenli `share_plus`) adaptörü.
class ShareUtilsLauncher implements ShareLauncher {
  const ShareUtilsLauncher();

  @override
  Future<void> shareText(
    String text, {
    String? subject,
    BuildContext? context,
  }) async {
    await ShareUtils.shareText(text, subject: subject, context: context);
  }
}

/// İbadeti bölmeyen, ödül/baskı/yıldız şartı içermeyen gönüllü tavsiye & değerlendirme servisi.
class OrganicRecommendMilestoneService {
  static const String googlePlayUrl =
      'https://play.google.com/store/apps/details?id=com.akarworks.zikirce';
  static const String appStoreUrl =
      'https://apps.apple.com/tr/app/zikirce/id6816684666';
  static const String portalUrl = ZikirceShareBranding.downloadUrl;

  static const int cooldownDays = 120;
  static const int minUsageDays = 7;
  static const int maxYearlyPrompts = 2;

  static const String prefFirstLaunchAt = 'OrganicRecommend_FirstLaunchAt';
  static const String prefLastPromptedAt = 'OrganicRecommend_LastPromptedAt';
  static const String prefYearlyCount = 'OrganicRecommend_YearlyCount';
  static const String prefYearlyYear = 'OrganicRecommend_YearlyYear';
  static const String prefCompletedMilestones =
      'OrganicRecommend_CompletedMilestones';

  final StoreLinkLauncher _storeLinkLauncher;
  final ShareLauncher _shareLauncher;
  final DateTime Function() _clock;

  const OrganicRecommendMilestoneService({
    StoreLinkLauncher storeLinkLauncher = const UrlStoreLinkLauncher(),
    ShareLauncher shareLauncher = const ShareUtilsLauncher(),
    DateTime Function() clock = DateTime.now,
  })  : _storeLinkLauncher = storeLinkLauncher,
        _shareLauncher = shareLauncher,
        _clock = clock;

  /// Aktif ibadet veya TV Rahle modunda kesinlikle `false` döner.
  /// Yıldız şartı, rozet veya baskı yoktur; yılda en fazla [maxYearlyPrompts]
  /// gösterim ve [cooldownDays] günlük soğuma uygulanır.
  bool canPrompt({
    required bool inWorshipFlow,
    required bool isTvMode,
    required int completedMilestones,
    required DateTime? firstLaunchAt,
    required int yearlyPromptCount,
    required DateTime? lastPromptedAt,
  }) {
    if (inWorshipFlow || isTvMode) return false;
    if (yearlyPromptCount >= maxYearlyPrompts) return false;

    final now = _clock();
    final hasMilestone = completedMilestones >= 1;
    final hasMinUsage =
        firstLaunchAt != null && now.difference(firstLaunchAt).inDays >= minUsageDays;
    if (!hasMilestone && !hasMinUsage) return false;

    if (lastPromptedAt != null &&
        now.difference(lastPromptedAt).inDays < cooldownDays) {
      return false;
    }
    return true;
  }

  /// Platforma göre doğrulanmış kanonik mağaza değerlendirme bağlantısını döndürür.
  static Uri resolveStoreReviewUri(TargetPlatform platform) {
    return switch (platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => Uri.parse(appStoreUrl),
      TargetPlatform.android => Uri.parse(googlePlayUrl),
      _ => Uri.parse(portalUrl),
    };
  }

  /// Sevdiklere gönderilecek reklamsız, sakin ve gönüllü tavsiye metni.
  static String buildRecommendMessage({required bool isTurkish}) {
    return isTurkish
        ? 'Reklamsız ve sade bir zikir, Kur’ân ve namaz vakti asistanı arayan sevdiklerinizle Zikirce’yi paylaşmak isterseniz:\n$portalUrl'
        : 'If you would like to share Zikirce — an ad-free dhikr, Quran, and prayer times companion — with your loved ones:\n$portalUrl';
  }

  Future<void> launchRecommendShare({
    required bool isTurkish,
    BuildContext? context,
  }) async {
    final text = buildRecommendMessage(isTurkish: isTurkish);
    final subject = isTurkish
        ? 'Zikirce — Reklamsız İbadet Asistanı'
        : 'Zikirce — Ad-Free Worship Companion';
    try {
      await _shareLauncher.shareText(text, subject: subject, context: context);
    } catch (e) {
      debugPrint('[OrganicRecommendMilestoneService] share failed: $e');
    }
  }

  Future<bool> openStoreReviewPage(TargetPlatform platform) async {
    final uri = resolveStoreReviewUri(platform);
    return _storeLinkLauncher.launchExternal(uri);
  }

  Future<void> recordFirstLaunchIfUnset({SharedPreferences? prefsOverride}) async {
    final prefs = prefsOverride ?? await SharedPreferences.getInstance();
    if (!prefs.containsKey(prefFirstLaunchAt)) {
      await prefs.setString(prefFirstLaunchAt, _clock().toIso8601String());
    }
  }

  Future<bool> canPromptFromPrefs({
    required bool inWorshipFlow,
    required bool isTvMode,
    int? completedMilestonesOverride,
    SharedPreferences? prefsOverride,
  }) async {
    if (inWorshipFlow || isTvMode) return false;
    final prefs = prefsOverride ?? await SharedPreferences.getInstance();
    final now = _clock();
    final firstLaunchRaw = prefs.getString(prefFirstLaunchAt);
    final lastPromptRaw = prefs.getString(prefLastPromptedAt);
    final storedYear = prefs.getInt(prefYearlyYear);
    final yearlyCount =
        storedYear == now.year ? (prefs.getInt(prefYearlyCount) ?? 0) : 0;
    final milestones = completedMilestonesOverride ??
        (prefs.getInt(prefCompletedMilestones) ?? 0);

    return canPrompt(
      inWorshipFlow: inWorshipFlow,
      isTvMode: isTvMode,
      completedMilestones: milestones,
      firstLaunchAt:
          firstLaunchRaw == null ? null : DateTime.tryParse(firstLaunchRaw),
      yearlyPromptCount: yearlyCount,
      lastPromptedAt:
          lastPromptRaw == null ? null : DateTime.tryParse(lastPromptRaw),
    );
  }

  Future<void> recordPromptShown({SharedPreferences? prefsOverride}) async {
    final prefs = prefsOverride ?? await SharedPreferences.getInstance();
    final now = _clock();
    final storedYear = prefs.getInt(prefYearlyYear);
    final nextCount =
        storedYear == now.year ? (prefs.getInt(prefYearlyCount) ?? 0) + 1 : 1;
    await prefs.setInt(prefYearlyYear, now.year);
    await prefs.setInt(prefYearlyCount, nextCount);
    await prefs.setString(prefLastPromptedAt, now.toIso8601String());
  }
}
