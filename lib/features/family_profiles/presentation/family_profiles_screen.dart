import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../scoring/presentation/personal_sensitivity_modal.dart';
import '../domain/family_profile_engine.dart';
import '../domain/family_profiles_repository.dart';
import 'widgets/family_profile_card.dart';
import 'widgets/family_profile_editor_sheet.dart';

class FamilyProfilesScreen extends StatefulWidget {
  const FamilyProfilesScreen({super.key});

  @override
  State<FamilyProfilesScreen> createState() => _FamilyProfilesScreenState();
}

class _FamilyProfilesScreenState extends State<FamilyProfilesScreen> {
  List<FamilyProfile> _profiles = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    if (mounted) setState(() => _isLoading = true);
    final loaded = await FamilyProfilesRepository.loadProfilesDeduplicated();
    if (!mounted) return;
    setState(() {
      _profiles = loaded;
      _isLoading = false;
    });
  }

  Future<void> _setActiveProfile(int id) async {
    await FamilyProfilesRepository.setActiveProfile(id);
    await _loadProfiles();
  }

  Future<void> _deleteProfile(int id) async {
    await FamilyProfilesRepository.deleteProfile(id);
    await _loadProfiles();
  }

  void _openCreateSheet() {
    FamilyProfileEditorSheet.showCreate(
      context,
      onSave: (name, restrictions) async {
        await FamilyProfilesRepository.createProfile(
          profileName: name,
          restrictions: restrictions,
        );
        await _loadProfiles();
      },
    );
  }

  void _openEditSheet(FamilyProfile profile) {
    FamilyProfileEditorSheet.showEdit(
      context,
      profile: profile,
      onActivate: () => _setActiveProfile(profile.id),
      onOpenSensitivity: () {
        PersonalSensitivityModal.show(
          context,
          profile: profile,
          onSaved: _loadProfiles,
        );
      },
      onSave: (name, restrictions) async {
        await FamilyProfileEngine.updateProfile(
          profileId: profile.id,
          profileName: name,
          restrictions: restrictions,
        );
        await _loadProfiles();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Aile Çoklu Sağlık Profilleri')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryEmerald,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Yeni Profil Ekle'),
        onPressed: _openCreateSheet,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primaryEmerald),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _profiles.length,
              itemBuilder: (context, index) {
                final profile = _profiles[index];
                return FamilyProfileCard(
                  profile: profile,
                  canDelete: !profile.isActive && _profiles.length > 1,
                  onEdit: () => _openEditSheet(profile),
                  onEditSensitivity: () => PersonalSensitivityModal.show(
                    context,
                    profile: profile,
                    onSaved: _loadProfiles,
                  ),
                  onSetActive: () => _setActiveProfile(profile.id),
                  onDelete: () => _deleteProfile(profile.id),
                );
              },
            ),
    );
  }
}
