import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Slayt 5: Google Bulut Yedekleme, profil adı ve günlük ibadet hedefleri kurulumu.
class OnboardingSlideProfileSetup extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final TextEditingController nameController;
  final int dailyZikirTarget;
  final int dailyQuranTarget;
  final bool isGoogleConnected;
  final String? googleUserEmail;
  final bool isProcessingBackup;
  final VoidCallback onGoogleSignIn;
  final ValueChanged<int> onZikirTargetChanged;
  final ValueChanged<int> onQuranTargetChanged;

  const OnboardingSlideProfileSetup({
    super.key,
    required this.colors,
    required this.l10n,
    required this.nameController,
    required this.dailyZikirTarget,
    required this.dailyQuranTarget,
    required this.isGoogleConnected,
    required this.googleUserEmail,
    required this.isProcessingBackup,
    required this.onGoogleSignIn,
    required this.onZikirTargetChanged,
    required this.onQuranTargetChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: SizedBox(
              height: 100,
              width: 100,
              child: Lottie.asset('assets/animations/yeni_bird.json', repeat: true),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.translate('Onboarding_Slide5Title'),
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: colors.primaryText),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.translate('Onboarding_Slide5Desc'),
            style: TextStyle(fontSize: 12.5, color: colors.secondaryTextAlt),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          _OnboardingCloudBackupCard(
            colors: colors,
            l10n: l10n,
            isGoogleConnected: isGoogleConnected,
            googleUserEmail: googleUserEmail,
            isProcessingBackup: isProcessingBackup,
            onGoogleSignIn: onGoogleSignIn,
          ),
          const SizedBox(height: 14),
          Text(
            l10n.translate('Settings_ProfileName'),
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: colors.primaryText),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: nameController,
            style: TextStyle(color: colors.primaryText, fontSize: 14),
            decoration: InputDecoration(
              filled: true,
              fillColor: colors.cardBackgroundAlt,
              hintText: l10n.translate('Onboarding_Slide5NamePlaceholder'),
              hintStyle: TextStyle(color: colors.secondaryTextAlt, fontSize: 13),
              prefixIcon: const Icon(Icons.person_rounded, size: 18),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: colors.borderStroke)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: colors.borderStroke)),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _OnboardingGoalStepperCard(
                  label: l10n.translate('Onboarding_Slide5ZikirGoal'),
                  valueText: '$dailyZikirTarget',
                  colors: colors,
                  onDecrement: () {
                    if (dailyZikirTarget > 33) onZikirTargetChanged(dailyZikirTarget - 33);
                  },
                  onIncrement: () => onZikirTargetChanged(dailyZikirTarget + 33),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _OnboardingGoalStepperCard(
                  label: l10n.translate('Onboarding_Slide5QuranGoal'),
                  valueText: '$dailyQuranTarget sf',
                  colors: colors,
                  onDecrement: () {
                    if (dailyQuranTarget > 1) onQuranTargetChanged(dailyQuranTarget - 1);
                  },
                  onIncrement: () => onQuranTargetChanged(dailyQuranTarget + 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _OnboardingCloudBackupCard extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final bool isGoogleConnected;
  final String? googleUserEmail;
  final bool isProcessingBackup;
  final VoidCallback onGoogleSignIn;

  const _OnboardingCloudBackupCard({
    required this.colors,
    required this.l10n,
    required this.isGoogleConnected,
    required this.googleUserEmail,
    required this.isProcessingBackup,
    required this.onGoogleSignIn,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isGoogleConnected
              ? [const Color(0xFF065F46), const Color(0xFF047857)]
              : [const Color(0xFF1E293B), const Color(0xFF0F172A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isGoogleConnected ? const Color(0xFF10B981) : colors.borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('☁️', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Text(l10n.translate('Onboarding_Slide5BackupTitle'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
              const Spacer(),
              if (isGoogleConnected) const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 18),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            isGoogleConnected ? 'Bağlı Hesap: ${googleUserEmail ?? 'Google Drive'}' : l10n.translate('Onboarding_Slide5BackupDesc'),
            style: const TextStyle(color: Colors.white70, fontSize: 11.5, height: 1.3),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton.icon(
              onPressed: isProcessingBackup ? null : onGoogleSignIn,
              style: ElevatedButton.styleFrom(
                backgroundColor: isGoogleConnected ? const Color(0xFF059669) : Colors.white,
                foregroundColor: isGoogleConnected ? Colors.white : Colors.black87,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 1,
              ),
              icon: isProcessingBackup
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : (isGoogleConnected
                      ? const Icon(Icons.cloud_download_rounded, size: 18)
                      : const Text('G', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF4285F4)))),
              label: Text(
                isProcessingBackup
                    ? (l10n.isTurkish ? 'Yedekler Aranıyor...' : 'Searching Backups...')
                    : (isGoogleConnected
                        ? (l10n.isTurkish ? 'Buluttaki Yedeği Geri Yükle 📥' : 'Restore Backup from Cloud 📥')
                        : l10n.translate('Onboarding_Slide5GoogleBtn')),
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingGoalStepperCard extends StatelessWidget {
  final String label;
  final String valueText;
  final AppThemeColors colors;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  const _OnboardingGoalStepperCard({
    required this.label,
    required this.valueText,
    required this.colors,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: colors.secondaryTextAlt, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(valueText, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: colors.accent)),
              Row(
                children: [
                  _MiniStepButton(icon: Icons.remove, onTap: onDecrement, colors: colors),
                  const SizedBox(width: 4),
                  _MiniStepButton(icon: Icons.add, onTap: onIncrement, colors: colors),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final AppThemeColors colors;

  const _MiniStepButton({required this.icon, required this.onTap, required this.colors});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: colors.cardBackground, borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, size: 14, color: colors.primaryText),
      ),
    );
  }
}
