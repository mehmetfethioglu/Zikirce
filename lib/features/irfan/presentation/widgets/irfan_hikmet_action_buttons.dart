import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/irfan_models.dart';
import 'irfan_seljuk_star_painter.dart';

const Color _emeraldSuccess = Color(0xFF10B981);
const Color _seljukGold = Color(0xFFD4A574);

/// Hikmet kartı üst rozet, durum başlığı ve kalkan/altın etiketi satırı.
class IrfanHikmetHeaderRow extends StatelessWidget {
  final bool isCorrect;
  final bool isShieldUsed;

  const IrfanHikmetHeaderRow({
    super.key,
    required this.isCorrect,
    required this.isShieldUsed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    return Row(
      children: [
        IrfanSeljukStarBadge(
          size: 28,
          color: isCorrect ? _emeraldSuccess : _seljukGold,
          accentColor: _seljukGold,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            isCorrect
                ? (isTr
                    ? 'İsabet! Hikmet & Sahih Kaynak'
                    : 'Correct! Wisdom & Authentic Source')
                : (isTr
                    ? 'Hikmet Notu • Öğrenme Fırsatı'
                    : 'Wisdom Note • Learning Moment'),
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.bold,
              color: isCorrect ? _emeraldSuccess : colors.primaryText,
            ),
          ),
        ),
        if (isCorrect && isShieldUsed)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _emeraldSuccess.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              isTr ? '🛡️ Kalkan' : '🛡️ Shielded',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: _emeraldSuccess,
              ),
            ),
          )
        else if (isCorrect && IrfanEconomyConfig.correctGoldReward > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _seljukGold.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '+${IrfanEconomyConfig.correctGoldReward} 🪙',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: colors.primaryText,
              ),
            ),
          ),
      ],
    );
  }
}

/// Hanefî / Şâfiî mezhep mukayese kutusu.
class IrfanHikmetFiqhNoteBox extends StatelessWidget {
  final String? hanafi;
  final String? shafii;

  const IrfanHikmetFiqhNoteBox({super.key, this.hanafi, this.shafii});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.accent.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isTr ? '⚖️ Mezhep Mukayese Notu' : '⚖️ Comparative Fiqh Note',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: colors.accent,
            ),
          ),
          if (hanafi != null && hanafi!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '• ${isTr ? 'Hanefî' : 'Hanafi'}: $hanafi',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: colors.primaryText,
              ),
            ),
          ],
          if (shafii != null && shafii!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '• ${isTr ? 'Şâfiî' : 'Shafi\'i'}: $shafii',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: colors.primaryText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Hata kalkanı ile telafi aksiyon butonu.
class IrfanMistakeShieldCtaButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const IrfanMistakeShieldCtaButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () {
          HapticService.selectionClick();
          onTap();
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: _seljukGold.withValues(alpha: 0.18),
          foregroundColor: colors.primaryText,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          side: BorderSide(color: _seljukGold.withValues(alpha: 0.65)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
      ),
    );
  }
}

/// Yanlış cevap sonrası ilmihal veya Külliyat okuma köprüsü butonu.
class IrfanWrongAnswerStudyButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const IrfanWrongAnswerStudyButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () {
          HapticService.selectionClick();
          onTap();
        },
        icon: Icon(icon, size: 17, color: colors.accent),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: colors.primaryText,
          ),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          backgroundColor: colors.accent.withValues(alpha: 0.06),
          side: BorderSide(color: colors.accent.withValues(alpha: 0.35)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),
    );
  }
}

/// Sahih kaynak referans satırı.
class IrfanHikmetSourceBadge extends StatelessWidget {
  final String sourceRef;

  const IrfanHikmetSourceBadge({super.key, required this.sourceRef});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: colors.pageBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_outlined, size: 16, color: colors.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              sourceRef,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors.secondaryTextAlt,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bağlı zikri hemen pratik etme aksiyon butonu.
class IrfanPracticeZikirButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const IrfanPracticeZikirButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () {
          HapticService.selectionClick();
          onTap();
        },
        icon: Icon(Icons.fingerprint_rounded, size: 18, color: colors.accent),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: colors.accent,
          ),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          side: BorderSide(color: colors.accent),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),
    );
  }
}
