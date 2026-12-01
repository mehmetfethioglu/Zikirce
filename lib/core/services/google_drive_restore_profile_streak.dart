import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/gamification/models/user_rank.dart';
import '../database/app_database.dart';
import '../session/session_manager_service.dart';
import '../session/user_session.dart';
import '../utils/pref_utils.dart';
import 'google_drive_auth_helper.dart';

class GoogleDriveProfileAndStreakRestorer {
  final GoogleDriveBackupPrefsHelper sp;

  const GoogleDriveProfileAndStreakRestorer({required this.sp});

  Future<void> restoreUserProfile({
    required Map<String, dynamic> data,
    required AppDatabase db,
    required SharedPreferences prefs,
  }) async {
    try {
      final userProfile = data['UserProfile'] ?? data['userProfile'];
      if (userProfile is! Map<String, dynamic>) return;
      final displayName = userProfile['DisplayName'] ??
          userProfile['displayName'] ??
          userProfile['userName'];
      final finalName =
          (displayName != null && displayName.toString().trim().isNotEmpty)
              ? displayName.toString().trim()
              : null;
      if (finalName != null) {
        await sp.setString(prefs, 'user_display_name', finalName);
        await sp.setString(prefs, 'UserDisplayName', finalName);
      }

      final resolvedAvatarPath = await _resolveRestoredAvatarPath(
        avatarBase64: userProfile['AvatarBase64'] ?? userProfile['avatarBase64'],
        avatarPath: userProfile['AvatarPath'] ?? userProfile['avatarPath'],
      );
      if (resolvedAvatarPath.isNotEmpty) {
        await sp.setString(prefs, 'UserProfileImage', resolvedAvatarPath);
        await sp.setString(prefs, 'avatar', resolvedAvatarPath);
      }
      await _upsertProfileAndSession(db, finalName, resolvedAvatarPath);
    } catch (e) {
      debugPrint('[GoogleDrive] UserProfile restore warning: $e');
    }
  }

  Future<String> _resolveRestoredAvatarPath({
    required dynamic avatarBase64,
    required dynamic avatarPath,
  }) async {
    if (avatarBase64 != null && avatarBase64.toString().isNotEmpty) {
      try {
        final bytes = base64Decode(avatarBase64.toString().trim());
        final docDir = await getApplicationDocumentsDirectory();
        final targetSid = sp.sessionId ?? UserSession.defaultSessionId;
        final newFile = File(p.join(
          docDir.path,
          'profile_${targetSid}_${DateTime.now().millisecondsSinceEpoch}.jpg',
        ));
        await newFile.writeAsBytes(bytes);
        return newFile.path;
      } catch (e) {
        debugPrint('[GoogleDrive] AvatarBase64 decode error: $e');
      }
    }
    if (avatarPath == null || avatarPath.toString().isEmpty) return '';
    final pStr = avatarPath.toString().trim();
    if (pStr.startsWith('assets/') ||
        pStr.startsWith('http://') ||
        pStr.startsWith('https://')) {
      return pStr;
    }
    final directFile = File(pStr);
    if (directFile.existsSync()) return directFile.path;
    try {
      final docDir = await getApplicationDocumentsDirectory();
      final candidate = File(p.join(docDir.path, p.basename(pStr)));
      if (candidate.existsSync()) return candidate.path;
    } catch (e) {
      debugPrint('[google_drive_restore_profile_streak.dart] suppressed: $e');
    }
    return '';
  }

  Future<void> _upsertProfileAndSession(
    AppDatabase db,
    String? finalName,
    String resolvedAvatarPath,
  ) async {
    try {
      final existing = await db.select(db.userProfiles).getSingleOrNull();
      if (existing != null) {
        await (db.update(db.userProfiles)
              ..where((t) => t.id.equals(existing.id)))
            .write(existing.copyWith(
          userName: finalName ?? existing.userName,
          avatar:
              resolvedAvatarPath.isNotEmpty ? resolvedAvatarPath : existing.avatar,
        ));
      } else {
        await db.into(db.userProfiles).insert(
          UserProfilesCompanion(
            userName: Value(finalName ?? 'Zâkir'),
            avatar: Value(resolvedAvatarPath.isNotEmpty
                ? resolvedAvatarPath
                : 'assets/images/avatar_male_1.png'),
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    } catch (e) {
      debugPrint('[google_drive_restore_profile_streak.dart] suppressed: $e');
    }
    try {
      final currentSid = sp.sessionId ?? UserSession.defaultSessionId;
      final sessions = await SessionManagerService.loadSessions();
      final sIndex = sessions.indexWhere((s) => s.id == currentSid);
      if (sIndex != -1) {
        final s = sessions[sIndex];
        await SessionManagerService.updateSession(s.copyWith(
          displayName: finalName ?? s.displayName,
          avatar: resolvedAvatarPath.isNotEmpty ? resolvedAvatarPath : s.avatar,
        ));
      }
    } catch (e) {
      debugPrint('[GoogleDrive] SessionManagerService profile sync error: $e');
    }
  }

  Future<void> restoreUserStreak({
    required Map<String, dynamic> data,
    required AppDatabase db,
    required SharedPreferences prefs,
  }) async {
    try {
      final userStreak = data['UserStreak'] ??
          data['userStreak'] ??
          (data['UserStreaks'] is List
              ? (data['UserStreaks'] as List).firstOrNull
              : null);
      if (userStreak is! Map<String, dynamic>) return;

      final currentStreak = GoogleDriveBackupPrefsHelper.parseInt(
          userStreak['CurrentStreak'] ?? userStreak['currentStreak'], 0);
      final longestStreak = GoogleDriveBackupPrefsHelper.parseInt(
          userStreak['LongestStreak'] ??
              userStreak['bestStreak'] ??
              userStreak['BestStreak'],
          0);
      final totalActiveDays = GoogleDriveBackupPrefsHelper.parseInt(
          userStreak['TotalActiveDays'] ?? userStreak['totalDays'], 0);
      final shieldCount = GoogleDriveBackupPrefsHelper.parseInt(
          userStreak['ShieldCount'] ??
              userStreak['freezeCount'] ??
              userStreak['ZikirProtectionCount'],
          2);
      final lastActiveUnix = GoogleDriveBackupPrefsHelper.parseInt(
          userStreak['LastActiveDateUnix'], 0);
      final lastDateStr = lastActiveUnix > 0
          ? DateTime.fromMillisecondsSinceEpoch(lastActiveUnix * 1000)
              .toIso8601String()
              .split('T')
              .first
          : DateTime.now().toIso8601String().split('T').first;

      final unlockedBirds = userStreak['UnlockedBirds']?.toString();
      if (unlockedBirds != null && unlockedBirds.isNotEmpty) {
        await sp.setString(prefs, 'UnlockedBirds', unlockedBirds);
      }

      final sfx = sp.isDefaultSession ? '' : '_${sp.sessionId}';
      final remoteDiamonds = GoogleDriveBackupPrefsHelper.tryParseInt(
        userStreak['DiamondCount'] ??
            (data['AppSettings'] is Map
                ? data['AppSettings']['DiamondCount']
                : null) ??
            (data['Gamification'] is Map
                ? data['Gamification']['DiamondCount']
                : null),
      );
      final remoteGold = GoogleDriveBackupPrefsHelper.tryParseInt(
        userStreak['GoldCount'] ??
            userStreak['OverflowBadgeCount'] ??
            (data['AppSettings'] is Map
                ? data['AppSettings']['GoldCount']
                : null) ??
            (data['Gamification'] is Map
                ? data['Gamification']['GoldCount']
                : null),
      );
      final curDiamonds = PrefUtils.getIntFromKeys(
          prefs, ['DiamondCount$sfx', 'DiamondCount'], 0);
      final curGold =
          PrefUtils.getIntFromKeys(prefs, ['GoldCount$sfx', 'GoldCount'], 0);
      final finalDiamonds = max(curDiamonds, remoteDiamonds ?? 0);
      final finalGold = max(curGold, remoteGold ?? (currentStreak * 50));
      if (finalDiamonds > 0) {
        await sp.setInt(prefs, 'DiamondCount', finalDiamonds);
      }
      if (finalGold > 0) await sp.setInt(prefs, 'GoldCount', finalGold);

      final rankObj = UserRank.calculateRank(currentStreak * 100);
      await db.into(db.userStreaks).insert(
        UserStreaksCompanion(
          id: const Value(1),
          currentStreak: Value(currentStreak),
          bestStreak: Value(longestStreak),
          totalDays: Value(totalActiveDays),
          lastDate: Value(lastDateStr),
          freezeCount: Value(shieldCount),
          multiplier: const Value(1.0),
          xp: Value(finalGold > 0 ? finalGold : (currentStreak * 50)),
          rank: Value(rankObj.name),
        ),
        mode: InsertMode.insertOrReplace,
      );
    } catch (e) {
      debugPrint('[GoogleDrive] UserStreak restore warning: $e');
    }
  }
}
