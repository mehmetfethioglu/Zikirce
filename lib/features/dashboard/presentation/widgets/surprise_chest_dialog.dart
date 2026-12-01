import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/sound_pool_service.dart';
import '../../../gamification/models/surprise_chest_reward.dart';
import 'surprise_chest_reward_card.dart';

class SurpriseChestDialog extends StatefulWidget {
  final SurpriseChestReward reward;
  final VoidCallback? onClaimed;

  const SurpriseChestDialog({
    super.key,
    required this.reward,
    this.onClaimed,
  });

  static Future<void> show(
    BuildContext context, {
    required SurpriseChestReward reward,
    VoidCallback? onClaimed,
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'SurpriseChest',
      barrierColor: Colors.black.withValues(alpha: 0.75),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, __, ___) => SurpriseChestDialog(
        reward: reward,
        onClaimed: onClaimed,
      ),
      transitionBuilder: (context, anim, _, child) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
          child: FadeTransition(opacity: anim, child: child),
        );
      },
    );
  }

  @override
  State<SurpriseChestDialog> createState() => _SurpriseChestDialogState();
}

class _SurpriseChestDialogState extends State<SurpriseChestDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _shakeController;
  bool _isOpened = false;
  String _chestEmoji = '📦';
  double _chestScale = 1.0;
  double _glowScale = 1.0;
  double _glowOpacity = 0.15;
  bool _showReward = false;
  String _promptText = 'Açmak için sandığa dokunun!';

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _handleChestTap() async {
    if (_isOpened) return;
    setState(() {
      _isOpened = true;
      _promptText = 'Sandık Açılıyor...';
    });

    HapticService.countTap();

    // 1. Shake animation (4 cycles)
    for (int i = 0; i < 4; i++) {
      if (!mounted) return;
      await _shakeController.forward(from: 0.0);
    }

    if (!mounted) return;

    // 2. Chest opening transition
    setState(() {
      _chestEmoji = '🔓';
    });

    await Future.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;

    setState(() {
      _chestEmoji = '🎁';
      _chestScale = 1.25;
      _glowScale = 1.4;
      _glowOpacity = 0.45;
      _showReward = true;
      _promptText = widget.reward.message;
    });

    HapticService.targetReached();
    SoundPoolService.playChirp(type: 'bulbul');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 330,
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF151F32) : Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 32,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Title Header
              const Text(
                '🎉 ALTIN GÜN SÜRPRİZİ! 🎉',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFEAB308),
                  letterSpacing: 2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Sürpriz Sandık',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              // 2. Chest & Glow Animation Area
              _ChestShakeArea(
                onTap: _handleChestTap,
                glowScale: _glowScale,
                glowOpacity: _glowOpacity,
                shakeController: _shakeController,
                isOpened: _isOpened,
                showReward: _showReward,
                chestScale: _chestScale,
                chestEmoji: _chestEmoji,
              ),

              const SizedBox(height: 12),

              // 3. Reward Display Card (revealed after open)
              AnimatedOpacity(
                opacity: _showReward ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 350),
                child: _showReward
                    ? SurpriseChestRewardCard(reward: widget.reward, isDark: isDark)
                    : const SizedBox(height: 80),
              ),

              const SizedBox(height: 12),

              // 4. Prompt Message
              Text(
                _promptText,
                style: TextStyle(
                  fontSize: 12.5,
                  fontStyle: _showReward ? FontStyle.normal : FontStyle.italic,
                  color: _showReward ? colors.primaryText : colors.secondaryTextAlt,
                  height: 1.35,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 18),

              // 5. Action Button
              _ChestClaimButton(
                showReward: _showReward,
                isPendingYatsi: widget.reward.isPendingYatsi,
                onClaim: () {
                  HapticService.selectionClick();
                  Navigator.of(context).pop();
                  widget.onClaimed?.call();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChestClaimButton extends StatelessWidget {
  final bool showReward;
  final bool isPendingYatsi;
  final VoidCallback onClaim;

  const _ChestClaimButton({
    required this.showReward,
    required this.isPendingYatsi,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: showReward ? onClaim : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFEAB308),
          disabledBackgroundColor: const Color(0xFFEAB308).withValues(alpha: 0.3),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white60,
          elevation: showReward ? 4 : 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          isPendingYatsi
              ? 'Tamam (Yatsı Namazında Aktarılacak)'
              : 'Ödülü Al ve Devam Et',
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

class _ChestShakeArea extends StatelessWidget {
  final VoidCallback onTap;
  final double glowScale;
  final double glowOpacity;
  final AnimationController shakeController;
  final bool isOpened;
  final bool showReward;
  final double chestScale;
  final String chestEmoji;

  const _ChestShakeArea({
    required this.onTap,
    required this.glowScale,
    required this.glowOpacity,
    required this.shakeController,
    required this.isOpened,
    required this.showReward,
    required this.chestScale,
    required this.chestEmoji,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 150,
        height: 140,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedScale(
              scale: glowScale,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutBack,
              child: AnimatedOpacity(
                opacity: glowOpacity,
                duration: const Duration(milliseconds: 350),
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFFFD700),
                  ),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: shakeController,
              builder: (context, child) {
                final offset = isOpened && !showReward
                    ? (12 * (shakeController.value < 0.5 ? 1 : -1) * (1 - shakeController.value))
                    : 0.0;
                return Transform.translate(
                  offset: Offset(offset, 0),
                  child: AnimatedScale(
                    scale: chestScale,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutBack,
                    child: Text(chestEmoji, style: const TextStyle(fontSize: 84)),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
