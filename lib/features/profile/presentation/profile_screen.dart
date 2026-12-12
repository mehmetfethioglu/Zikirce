import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../family_profiles/domain/family_profile_engine.dart';
import '../../family_profiles/presentation/family_profiles_screen.dart';
import '../../scoring/presentation/personal_sensitivity_modal.dart';
import '../domain/badge_definitions.dart';
import '../domain/google_auth_sync_service.dart';
import '../domain/user_profile_service.dart';
import 'widgets/profile_backup_and_modals.dart';
import 'widgets/profile_badges_section.dart';
import 'widgets/profile_header_card.dart';
import 'widgets/profile_stats_and_nutrition_section.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  BadgeCategory? _selectedCategory;
  FamilyProfile? _activeProfile;

  @override
  void initState() {
    super.initState();
    _loadActiveProfile();
  }

  Future<void> _loadActiveProfile() async {
    try {
      final active = await FamilyProfileEngine.getActiveProfile();
      if (mounted) {
        setState(() => _activeProfile = active);
      }
    } catch (e) {
      debugPrint('ProfileScreen._loadActiveProfile fallback: $e');
    }
  }

  String _presetLabel(String presetId) {
    switch (presetId) {
      case 'diabetes':
        return '🩺 Diyabet Modu';
      case 'clean_eating':
        return '🌿 Temiz & Katkısız';
      case 'heart_health':
        return '🫀 Kalp Dostu';
      case 'child_safe':
        return '👶 Çocuk Güvenli';
      case 'custom':
      default:
        return '⚙️ Özel Ayarlar';
    }
  }

  Future<void> _openFamilyProfiles() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const FamilyProfilesScreen()),
    );
    await _loadActiveProfile();
  }

  void _openSensitivities() {
    if (_activeProfile != null) {
      PersonalSensitivityModal.show(
        context,
        profile: _activeProfile!,
        onSaved: _loadActiveProfile,
      );
      return;
    }
    _openFamilyProfiles();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Profil & Katkı Rozetleri',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          UserProfileService.instance,
          GoogleAuthSyncService.instance,
        ]),
        builder: (context, _) {
          final profile = UserProfileService.instance.profile;
          final levelInfo = UserProfileService.instance.levelInfo;
          final presetLabel = _activeProfile != null
              ? _presetLabel(_activeProfile!.sensitivity.presetId)
              : 'Temiz & Katkısız';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProfileHeaderCard(
                  profile: profile,
                  levelInfo: levelInfo,
                  onTapAvatar: () => showProfileAvatarPickerModal(context),
                  onTapEditName: () => showProfileEditNameDialog(context, profile.displayName),
                ),
                const SizedBox(height: 20),
                Text(
                  'Katkı İstatistikleri',
                  style: TextStyle(color: context.textPrimaryColor, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                ProfileStatsGrid(profile: profile),
                const SizedBox(height: 24),
                ProfileNutritionScoringCard(
                  activeProfile: _activeProfile,
                  presetLabel: presetLabel,
                  onOpenFamilyProfiles: _openFamilyProfiles,
                  onOpenSensitivities: _openSensitivities,
                ),
                const SizedBox(height: 24),
                ProfileBadgesSection(
                  profile: profile,
                  selectedCategory: _selectedCategory,
                  onCategorySelected: (cat) => setState(() => _selectedCategory = cat),
                ),
                const SizedBox(height: 24),
                const ProfileChangelogTile(),
                const SizedBox(height: 16),
                const ProfileOfflineBackupAccordion(),
                const SizedBox(height: 30),
              ],
            ),
          );
        },
      ),
    );
  }
}
