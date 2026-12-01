import 'package:drift/drift.dart' show Value;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/database/app_database.dart';
import '../../../core/services/changelog_service.dart';

/// Tanıtım (Onboarding) profil, hedef ve Google Drive oturum I/O deposu.
class OnboardingPersistenceRepository {
  const OnboardingPersistenceRepository();

  Future<String?> loadSessionGoogleEmail(String sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('GoogleDrive_UserEmail') ??
        prefs.getString('GoogleDrive_UserEmail_$sessionId');
  }

  Future<UserProfile?> loadPrimaryProfile(AppDatabase db) async {
    return (await db.select(db.userProfiles).get()).firstOrNull;
  }

  Future<void> saveCompletedOnboarding({
    required AppDatabase db,
    required String name,
    required int dailyZikirTarget,
    required int dailyQuranTarget,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('IsOnboardingCompleted', true);
    await ChangelogService.markCurrentVersionAsSeen();

    if (name.isEmpty) return;

    final profile = (await db.select(db.userProfiles).get()).firstOrNull;
    if (profile != null) {
      await (db.update(db.userProfiles)..where((t) => t.id.equals(profile.id))).write(
        UserProfilesCompanion(
          userName: Value(name),
          dailyZikirTarget: Value(dailyZikirTarget),
        ),
      );
    }
    await prefs.setString('UserName', name);
    await prefs.setInt('DailyZikirTarget', dailyZikirTarget);
    await prefs.setInt('DailyQuranTarget', dailyQuranTarget);
  }
}
