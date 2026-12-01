import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/google_drive_backup_provider.dart';
import '../../../../core/services/changelog_service.dart';
import '../../../../core/services/google_oauth_sheet.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../data/onboarding_persistence_repository.dart';
import '../widgets/onboarding_cloud_restore_sheet.dart';
import '../widgets/onboarding_intro_slides.dart';
import '../widgets/onboarding_profile_setup_slide.dart';

/// Zikirce ilk kurulum ve özellik tanıtım (Onboarding) ekranı.
class OnboardingScreen extends ConsumerStatefulWidget {
  final bool isFromSettings;

  const OnboardingScreen({super.key, this.isFromSettings = false});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  final OnboardingPersistenceRepository _repo =
      const OnboardingPersistenceRepository();
  int _currentPage = 0;
  static const int _totalPages = 5;

  late TextEditingController _nameController;
  int _dailyZikirTarget = 100;
  int _dailyQuranTarget = 2;
  bool _isGoogleConnected = false;
  String? _googleUserEmail;
  bool _isProcessingBackup = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: 'Zâkir');
    _checkGoogleStatus();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _checkGoogleStatus() async {
    final service = ref.read(googleDriveBackupServiceProvider);
    final isSigned = await service.isSignedIn();
    final email = await service.getUserEmail();
    if (mounted) {
      setState(() {
        _isGoogleConnected = isSigned;
        _googleUserEmail = email;
      });
    }
  }

  Future<void> _handleGoogleSignIn() async {
    HapticFeedback.selectionClick();
    if (_isGoogleConnected) {
      await _restoreFromCloud();
      return;
    }

    final activeSession = ref.read(activeSessionProvider);
    final success =
        await GoogleOAuthSheet.startOAuth(context, sessionId: activeSession.id);
    if (!success) return;

    await _checkGoogleStatus();
    final googleEmail = await _repo.loadSessionGoogleEmail(activeSession.id);
    if (googleEmail != null && googleEmail.isNotEmpty) {
      ref.read(sessionProvider.notifier).updateSession(
            activeSession.copyWith(isCloud: true, email: googleEmail),
          );
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.translate('Settings_GoogleDriveConnected')),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
      await _restoreFromCloud();
    }
  }

  Future<void> _restoreFromCloud() async {
    final service = ref.read(googleDriveBackupServiceProvider);
    setState(() => _isProcessingBackup = true);

    try {
      final backups = await service.listCloudBackups();
      if (mounted) setState(() => _isProcessingBackup = false);
      if (!mounted) return;

      if (backups.isEmpty) {
        final confirm = await showOnboardingDefaultRestoreDialog(context);
        if (confirm != true || !mounted) return;
        setState(() => _isProcessingBackup = true);
        final count = await service.restoreFromCloud();
        await _onRestoreSuccess(count, 'Varsayılan Yedek');
        return;
      }

      final selectedBackup =
          await showOnboardingBackupPickerSheet(context, backups);
      if (selectedBackup == null || !mounted) return;

      setState(() => _isProcessingBackup = true);
      final count = await service.restoreFromCloud(
        fileId: selectedBackup.fileId,
        revisionId: selectedBackup.revisionId,
      );
      await _onRestoreSuccess(count, selectedBackup.displayName);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Geri yükleme hatası: $e')));
      }
    } finally {
      if (mounted) setState(() => _isProcessingBackup = false);
    }
  }

  Future<void> _onRestoreSuccess(int count, String backupName) async {
    final db = ref.read(databaseProvider);
    final profile = await _repo.loadPrimaryProfile(db);
    final activeSession = ref.read(activeSessionProvider);
    final googleEmail =
        await _repo.loadSessionGoogleEmail(activeSession.id) ?? activeSession.email;

    if (profile != null && mounted) {
      setState(() {
        _nameController.text = profile.userName;
        _dailyZikirTarget = profile.dailyZikirTarget;
      });
      ref.read(sessionProvider.notifier).updateSession(
            activeSession.copyWith(
              displayName: profile.userName,
              avatar: profile.avatar.isNotEmpty ? profile.avatar : activeSession.avatar,
              isCloud: googleEmail != null && googleEmail.isNotEmpty,
              email: googleEmail,
            ),
          );
    }

    ref.read(badgeRefreshTriggerProvider.notifier).state++;
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ $count zikir ve tüm verileriniz ($backupName) başarıyla geri yüklendi!',
          ),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
    }
  }

  Future<void> _finishOnboarding() async {
    HapticFeedback.mediumImpact();
    final name = _nameController.text.trim();
    await _repo.saveCompletedOnboarding(
      db: ref.read(databaseProvider),
      name: name,
      dailyZikirTarget: _dailyZikirTarget,
      dailyQuranTarget: _dailyQuranTarget,
    );
    if (name.isNotEmpty) {
      final activeSession = ref.read(activeSessionProvider);
      ref.read(sessionProvider.notifier).updateSession(
            activeSession.copyWith(displayName: name),
          );
    }
    if (!mounted) return;
    if (widget.isFromSettings) {
      Navigator.of(context).pop();
    } else {
      context.go('/');
    }
  }

  void _nextPage() {
    HapticFeedback.selectionClick();
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: colors.pageBackground,
      body: SafeArea(
        child: Column(
          children: [
            _OnboardingTopHeaderBar(
              colors: colors,
              l10n: l10n,
              showSkip: _currentPage < _totalPages - 1,
              onSkip: _finishOnboarding,
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _currentPage = index),
                children: [
                  OnboardingSlideZikir(colors: colors, l10n: l10n),
                  OnboardingSlideQuran(colors: colors, l10n: l10n),
                  OnboardingSlideMemorization(colors: colors, l10n: l10n),
                  OnboardingSlidePrayerWidgets(colors: colors, l10n: l10n),
                  OnboardingSlideProfileSetup(
                    colors: colors,
                    l10n: l10n,
                    nameController: _nameController,
                    dailyZikirTarget: _dailyZikirTarget,
                    dailyQuranTarget: _dailyQuranTarget,
                    isGoogleConnected: _isGoogleConnected,
                    googleUserEmail: _googleUserEmail,
                    isProcessingBackup: _isProcessingBackup,
                    onGoogleSignIn: _handleGoogleSignIn,
                    onZikirTargetChanged: (v) => setState(() => _dailyZikirTarget = v),
                    onQuranTargetChanged: (v) => setState(() => _dailyQuranTarget = v),
                  ),
                ],
              ),
            ),
            _OnboardingBottomNavBar(
              colors: colors,
              l10n: l10n,
              currentPage: _currentPage,
              totalPages: _totalPages,
              onNext: _nextPage,
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingTopHeaderBar extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final bool showSkip;
  final VoidCallback onSkip;

  const _OnboardingTopHeaderBar({
    required this.colors,
    required this.l10n,
    required this.showSkip,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Zikirce v${ChangelogService.effectiveVersionName}',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: colors.accent),
            ),
          ),
          if (showSkip)
            TextButton(
              onPressed: onSkip,
              style: TextButton.styleFrom(
                foregroundColor: colors.secondaryTextAlt,
                textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              child: Text(l10n.translate('Onboarding_Skip')),
            )
          else
            const SizedBox(height: 36),
        ],
      ),
    );
  }
}

class _OnboardingBottomNavBar extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final int currentPage;
  final int totalPages;
  final VoidCallback onNext;

  const _OnboardingBottomNavBar({
    required this.colors,
    required this.l10n,
    required this.currentPage,
    required this.totalPages,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final isLast = currentPage == totalPages - 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: List.generate(
              totalPages,
              (index) => AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.only(right: 6),
                height: 7,
                width: currentPage == index ? 24 : 7,
                decoration: BoxDecoration(
                  color: currentPage == index
                      ? colors.accent
                      : colors.borderStroke.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: onNext,
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 3,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isLast ? l10n.translate('Onboarding_StartBtn') : l10n.translate('Onboarding_NextBtn'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 0.5),
                ),
                const SizedBox(width: 6),
                Icon(isLast ? Icons.check_circle_rounded : Icons.arrow_forward_rounded, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
