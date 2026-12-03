import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import '../session/session_manager_service.dart';
import '../session/user_session.dart';
import '../utils/pref_utils.dart';
import 'cloud_sync_payload_codec.dart';
import 'google_drive_auth_helper.dart';
import 'google_drive_settings_exporter.dart';

class GoogleDriveBackupExporter {
  final AppDatabase db;
  final GoogleDriveBackupPrefsHelper sp;

  const GoogleDriveBackupExporter({required this.db, required this.sp});

  Future<String> createBackupJson({
    bool pretty = false,
    bool includeAvatarBase64 = true,
  }) async {
    final fullBackup = await createBackupPayload(
      includeAvatarBase64: includeAvatarBase64,
    );
    return CloudSyncPayloadCodec.encodeJsonOffMainIsolate(
      fullBackup,
      pretty: pretty,
    );
  }

  Future<Map<String, dynamic>> createBackupPayload({
    bool includeAvatarBase64 = true,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final zikirs = await db.select(db.zikirs).get();
    final zikirLogs = await db.select(db.zikirLogs).get();
    final streaks = await db.select(db.userStreaks).get();
    final badges = await db.select(db.unlockedBadges).get();
    final plans = await db.select(db.memorizationPlans).get();
    final hatims = await db.select(db.hatims).get();
    final hatimProgress = await db.select(db.hatimCuzProgresses).get();
    final kazaPrayers = await db.select(db.kazaPrayers).get();
    final prayerLogs = await db.select(db.prayerAnswerLogs).get();
    final kazaMelts = await db.select(db.kazaMeltLogs).get();
    final bookmarks = await db.select(db.juzBookmarks).get();

    final firstStreak = streaks.isNotEmpty ? streaks.first : null;
    final totalZikir = zikirs.fold<int>(0, (sum, z) => sum + z.totalCount);
    final profileRes = await _exportUserProfile(
      prefs: prefs,
      totalZikir: totalZikir,
      currentStreak: firstStreak?.currentStreak ?? 0,
      includeAvatarBase64: includeAvatarBase64,
    );
    final sfx = sp.isDefaultSession ? '' : '_${sp.sessionId}';
    final now = DateTime.now();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final curDiamonds =
        PrefUtils.getIntFromKeys(prefs, ['DiamondCount$sfx', 'DiamondCount'], 0);
    final curGold = PrefUtils.getIntFromKeys(
        prefs, ['GoldCount$sfx', 'GoldCount'], firstStreak?.xp ?? 0);
    final appSettings = await exportGoogleDriveAppSettings(
      db: db, sp: sp, prefs: prefs, sfx: sfx, todayStr: todayStr,
      userDisplayName: profileRes.displayName, hatims: hatims, badges: badges,
      curDiamonds: curDiamonds, curGold: curGold,
    );
    return _assembleBackupPayload(
      now: now, todayStr: todayStr, prefs: prefs, zikirs: zikirs,
      zikirLogs: zikirLogs, hatims: hatims, hatimProgress: hatimProgress,
      kazaPrayers: kazaPrayers, prayerLogs: prayerLogs, kazaMelts: kazaMelts,
      bookmarks: bookmarks, plans: plans, profileRes: profileRes,
      appSettings: appSettings, firstStreak: firstStreak,
      curDiamonds: curDiamonds, curGold: curGold,
    );
  }

  Map<String, dynamic> _assembleBackupPayload({
    required DateTime now,
    required String todayStr,
    required SharedPreferences prefs,
    required List<Zikir> zikirs,
    required List<ZikirLog> zikirLogs,
    required List<Hatim> hatims,
    required List<HatimCuzProgressesData> hatimProgress,
    required List<KazaPrayer> kazaPrayers,
    required List<PrayerAnswerLog> prayerLogs,
    required List<KazaMeltLog> kazaMelts,
    required List<JuzBookmark> bookmarks,
    required List<MemorizationPlan> plans,
    required ({String displayName, Map<String, dynamic> profileMap}) profileRes,
    required Map<String, dynamic> appSettings,
    required UserStreak? firstStreak,
    required int curDiamonds,
    required int curGold,
  }) =>
      {
        'AppVersion': '2.0',
        'BackupDate': now.toIso8601String(),
        'DeviceName': Platform.operatingSystem,
        'Zikirler': zikirs.map(_mapZikir).toList(),
        'ZikirLogs': zikirLogs.map(_mapZikirLog).toList(),
        'UserProfile': profileRes.profileMap,
        'Hatimler': hatims.map((h) => _mapHatim(h, prefs, todayStr)).toList(),
        'HatimCuzProgressList': hatimProgress
            .map((cp) => _mapCuzProgress(cp, profileRes.displayName))
            .toList(),
        'AppSettings': appSettings,
        'UserStreak': {
          'CurrentStreak': firstStreak?.currentStreak ?? 0,
          'LongestStreak': firstStreak?.bestStreak ?? 0,
          'LastActiveDateUnix': now.millisecondsSinceEpoch ~/ 1000,
          'TotalActiveDays': firstStreak?.totalDays ?? 0,
          'ShieldCount': firstStreak?.freezeCount ?? 3,
          'UsedShieldCount': 0,
          'KuranPagesReadCounter': 0,
          'OverflowBadgeCount': curGold,
          'DiamondCount': curDiamonds,
          'GoldCount': curGold,
          'UnlockedBirds': PrefUtils.getString(
              prefs, sp.sKey('UnlockedBirds'), 'yeni_bird.json'),
          'ZikirProtectionCount': firstStreak?.freezeCount ?? 3,
          'KuranProtectionCount': 0,
          'ZikirUsedProtectionCount': 0,
          'KuranUsedProtectionCount': 0,
        },
        'Gamification': {
          'DiamondCount': curDiamonds,
          'GoldCount': curGold,
          'ShieldCount': firstStreak?.freezeCount ?? 3,
        },
        'KazaPrayers': kazaPrayers.map(_mapKazaPrayer).toList(),
        'PrayerAnswerLogs': prayerLogs.map(_mapPrayerLog).toList(),
        'KazaMeltLogs': kazaMelts.map(_mapKazaMelt).toList(),
        'CompletedTasks': <Map<String, dynamic>>[],
        'StreakGapDays': <Map<String, dynamic>>[],
        'UserStreakHistories': <Map<String, dynamic>>[],
        'JuzBookmarks': bookmarks.map(_mapJuzBookmark).toList(),
        'MemorizationPlans': plans.map(_mapMemorizationPlan).toList(),
      };

  Map<String, dynamic> _mapZikir(Zikir z) => {
        'ZikirId': z.id,
        'ZikirAdi': z.name,
        'ArapceMetin': z.arabic ?? '',
        'ZikirMiktar': z.target,
        'Sayac': z.currentCount,
        'ZikirToplam': z.totalCount,
        'MaxSeyir': z.lap,
        'IsFavorite': z.isFavorite,
        'Kategori': z.category,
        'ZikirAciklama': z.soundEffect,
        'TarihUnix': z.createdAt.millisecondsSinceEpoch ~/ 1000,
        'SonPratikUnix': z.lastPracticed != null
            ? z.lastPracticed!.millisecondsSinceEpoch ~/ 1000
            : null,
        'KullaniciKartindaMi': true,
        'CicekGorsel': '',
        'CicekHarf': '',
      };

  Map<String, dynamic> _mapZikirLog(ZikirLog l) => {
        'LogId': l.id,
        'ZikirId': l.zikirId,
        'ZikirAdi': '',
        'CekilenMiktar': l.count,
        'TarihUnix': l.timestamp.millisecondsSinceEpoch ~/ 1000,
      };

  Map<String, dynamic> _mapHatim(
    Hatim h,
    SharedPreferences prefs,
    String todayStr,
  ) {
    final hToday = prefs.getInt('HatimTodayPages_${h.id}_$todayStr') ?? 0;
    final hLastRead = prefs.getString('HatimLastReadDate_${h.id}') ??
        h.createdAt.toIso8601String().split('T').first;
    return {
      'HatimId': int.tryParse(h.id.replaceAll(RegExp(r'\D'), '')) ?? 1,
      'RealHatimId': h.id,
      'id': h.id,
      'HatimAdi': h.title,
      'BaslangicTarihiUnix': h.createdAt.millisecondsSinceEpoch ~/ 1000,
      'BitisTarihiUnix': h.targetDate != null
          ? h.targetDate!.millisecondsSinceEpoch ~/ 1000
          : null,
      'TamamlanmaTarihiUnix':
          h.isCompleted ? DateTime.now().millisecondsSinceEpoch ~/ 1000 : null,
      'CurrentPage': h.completedPages,
      'CurrentCuz': (h.completedPages ~/ 20) + 1,
      'CompletedCuzCount': h.completedPages ~/ 20,
      'IsCompleted': h.isCompleted,
      'IsActive': !h.isCompleted,
      'Type': h.isGroup ? 1 : 0,
      'TrackingType': 0,
      'Status': h.isCompleted ? 2 : 1,
      'ParticipantCount': 1,
      'MyCuzCompletedCount': h.completedPages ~/ 20,
      'OthersCuzCompletedCount': 0,
      'DailyGoal': 20,
      'ReminderEnabled': false,
      'ReminderTimeTicks': null,
      'LastReadDate': hLastRead,
      'TodayReadPages': hToday,
      'UsedStreakProtections': 0,
    };
  }

  Map<String, dynamic> _mapCuzProgress(
          HatimCuzProgressesData cp, String userDisplayName) =>
      {
        'Id': cp.id,
        'HatimId': int.tryParse(cp.hatimId.replaceAll(RegExp(r'\D'), '')) ?? 1,
        'RealHatimId': cp.hatimId,
        'hatimId': cp.hatimId,
        'CuzNumber': cp.juzNo,
        'OwnerType': 0,
        'OwnerName': cp.readerName ?? userDisplayName,
        'Status': cp.isCompleted ? 2 : 0,
        'CompletedAtUnix': cp.completedAt != null
            ? cp.completedAt!.millisecondsSinceEpoch ~/ 1000
            : null,
        'LastPage': cp.juzNo * 20,
      };

  Map<String, dynamic> _mapKazaPrayer(KazaPrayer kp) => {
        'PrayerType': kp.prayerType,
        'prayerType': kp.prayerType,
        'CompletedCount': kp.completedCount,
        'completedCount': kp.completedCount,
        'TargetCount': kp.totalCount,
        'TotalCount': kp.totalCount,
        'totalCount': kp.totalCount,
      };

  Map<String, dynamic> _mapPrayerLog(PrayerAnswerLog pl) => {
        'Date': pl.dateStr,
        'DateStr': pl.dateStr,
        'dateStr': pl.dateStr,
        'PrayerName': pl.prayerType,
        'PrayerType': pl.prayerType,
        'prayerType': pl.prayerType,
        'Answer': pl.isPerformed ? 'Evet' : 'Hayır',
        'IsPerformed': pl.isPerformed,
        'isPerformed': pl.isPerformed,
        'Timestamp': DateTime.now().millisecondsSinceEpoch,
      };

  Map<String, dynamic> _mapKazaMelt(KazaMeltLog km) => {
        'Id': km.id,
        'Date': km.timestamp.toIso8601String(),
        'Amount': km.meltAmount,
        'Type': km.prayerType,
      };

  Map<String, dynamic> _mapJuzBookmark(JuzBookmark b) => {
        'JuzNo': b.juzNo,
        'JuzNumber': b.juzNo,
        'LastPage': b.lastPage,
        'Page': b.lastPage,
        'CreatedAtUnix': b.updatedAt.millisecondsSinceEpoch ~/ 1000,
      };

  Map<String, dynamic> _mapMemorizationPlan(MemorizationPlan p) => {
        'PageId': p.pageId,
        'SurahId': p.surahId ?? 0,
        'ScheduledReviewDateUnix':
            p.scheduledReviewDate.millisecondsSinceEpoch ~/ 1000,
        'State': p.state,
        'TimesReviewed': p.timesReviewed,
      };

  Future<({String displayName, Map<String, dynamic> profileMap})>
      _exportUserProfile({
    required SharedPreferences prefs,
    required int totalZikir,
    required int currentStreak,
    bool includeAvatarBase64 = true,
  }) async {
    final profile =
        (await (db.select(db.userProfiles)..limit(1)).get()).firstOrNull;
    final sfx = sp.isDefaultSession ? '' : '_${sp.sessionId}';
    final allSessions = await SessionManagerService.loadSessions();
    final matchingSession = allSessions.firstWhere(
      (s) => s.id == (sp.sessionId ?? UserSession.defaultSessionId),
      orElse: () => UserSession.defaultSession(),
    );
    var userDisplayName = _resolveUserDisplayName(
        prefs, sfx, profile, matchingSession.displayName);
    var avatarPath =
        _resolveAvatarPath(prefs, sfx, profile, matchingSession.avatar);
    final avatarBase64 =
        includeAvatarBase64 ? await _encodeAvatarBase64(avatarPath) : '';
    return (
      displayName: userDisplayName,
      profileMap: {
        'DisplayName': userDisplayName,
        'AvatarPath': avatarPath,
        'TotalZikir': totalZikir,
        'CurrentStreak': currentStreak,
        'LastZikirDateUnix': DateTime.now().millisecondsSinceEpoch ~/ 1000,
        'AvatarBase64': avatarBase64,
      },
    );
  }

  String _resolveUserDisplayName(
    SharedPreferences prefs,
    String sfx,
    UserProfile? profile,
    String sessionDisplayName,
  ) {
    var name = (profile != null &&
            profile.userName.isNotEmpty &&
            profile.userName != 'Zâkir')
        ? profile.userName
        : PrefUtils.getStringFromKeys(prefs, [
            'user_display_name$sfx',
            'UserDisplayName$sfx',
            if (sp.isDefaultSession) ...['user_display_name', 'UserDisplayName'],
          ], sessionDisplayName.isNotEmpty ? sessionDisplayName : 'Zâkir');
    if ((name.isEmpty || name == 'Zâkir') &&
        sessionDisplayName.isNotEmpty &&
        sessionDisplayName != 'Ana Profil' &&
        sessionDisplayName != 'Google Kullanıcısı') {
      name = sessionDisplayName;
    }
    return name;
  }

  String _resolveAvatarPath(
    SharedPreferences prefs,
    String sfx,
    UserProfile? profile,
    String sessionAvatar,
  ) {
    final path = (profile != null && profile.avatar.isNotEmpty)
        ? profile.avatar
        : PrefUtils.getStringFromKeys(prefs, [
            'UserProfileImage$sfx',
            'avatar$sfx',
            if (sp.isDefaultSession)
              ...['UserProfileImage', 'avatar', 'ProfileImagePath'],
          ], sessionAvatar);
    return path.isEmpty ? sessionAvatar : path;
  }

  Future<String> _encodeAvatarBase64(String avatarPath) async {
    if (avatarPath.isEmpty ||
        avatarPath.startsWith('assets/') ||
        avatarPath.startsWith('http')) {
      return '';
    }
    try {
      var avatarFile = File(avatarPath);
      if (!avatarFile.existsSync()) {
        final docDir = await getApplicationDocumentsDirectory();
        final candidate = File(p.join(docDir.path, p.basename(avatarPath)));
        if (candidate.existsSync()) avatarFile = candidate;
      }
      if (avatarFile.existsSync()) {
        final size = await avatarFile.length();
        if (size > CloudSyncPayloadCodec.maxAvatarBase64Bytes) {
          debugPrint('[GoogleDrive] AvatarBase64 skipped: file too large ($size bytes)');
          return '';
        }
        return base64Encode(await avatarFile.readAsBytes());
      }
    } catch (e) {
      debugPrint('[GoogleDrive] AvatarBase64 encode error: $e');
    }
    return '';
  }
}
