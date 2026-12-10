import 'package:flutter/material.dart';
import '../../domain/hifz_refik_models.dart';

/// Summary banner card for [HifzRefikCircleScreen].
class RefikSummaryCard extends StatelessWidget {
  final int memberCount;
  final int approvedCount;
  final int pendingCount;
  final Color cardBg;
  final VoidCallback onShareQr;
  final VoidCallback onAddMember;

  const RefikSummaryCard({
    super.key,
    required this.memberCount,
    required this.approvedCount,
    required this.pendingCount,
    required this.cardBg,
    required this.onShareQr,
    required this.onAddMember,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF0D9488).withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _MiniMetric(label: 'Halka', value: '$memberCount', color: const Color(0xFF0D9488))),
              Expanded(child: _MiniMetric(label: 'Onaylı Arz', value: '$approvedCount', color: const Color(0xFF10B981))),
              Expanded(child: _MiniMetric(label: 'Bekleyen', value: '$pendingCount', color: const Color(0xFFD97706))),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onShareQr,
                  icon: const Icon(Icons.qr_code_rounded, size: 17),
                  label: const Text('QR Paylaş', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  key: const Key('open_add_refik_btn'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D9488),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: onAddMember,
                  icon: const Icon(Icons.person_add_rounded, size: 17),
                  label: const Text('Refik / Hoca Ekle', style: TextStyle(fontSize: 12)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Companion member card showing role, progress metrics, and Arz trigger.
class RefikMemberCard extends StatelessWidget {
  final HifzRefikMember member;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryText;
  final Color secondaryText;
  final VoidCallback onSendArz;
  final VoidCallback onDelete;

  const RefikMemberCard({
    super.key,
    required this.member,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryText,
    required this.secondaryText,
    required this.onSendArz,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderStroke),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFF0D9488).withValues(alpha: 0.14),
            child: Text(member.role.emoji, style: const TextStyle(fontSize: 18)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: primaryText),
                ),
                const SizedBox(height: 2),
                Text(
                  '${member.role.label} • Sayfa ${member.currentPage} • ${member.memorizedCount} syf ezber',
                  style: TextStyle(fontSize: 11, color: secondaryText),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onSendArz,
            child: const Text('Ders Dinlet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.delete_outline_rounded, size: 18, color: secondaryText),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

/// Arz session log card with approval / review actions.
class ArzSessionCard extends StatelessWidget {
  final HifzArzSession session;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryText;
  final Color secondaryText;
  final VoidCallback onApprove;
  final VoidCallback onNeedsReview;

  const ArzSessionCard({
    super.key,
    required this.session,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryText,
    required this.secondaryText,
    required this.onApprove,
    required this.onNeedsReview,
  });

  @override
  Widget build(BuildContext context) {
    final Color badgeColor = switch (session.status) {
      HifzArzStatus.approved => const Color(0xFF10B981),
      HifzArzStatus.needsReview => const Color(0xFFEF4444),
      HifzArzStatus.pending => const Color(0xFFD97706),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Sayfa ${session.pageNumber} • ${session.refikName} (${session.stageLabel})',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: primaryText),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  session.status.label,
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: badgeColor),
                ),
              ),
            ],
          ),
          if (session.note.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(session.note, style: TextStyle(fontSize: 11.5, color: secondaryText)),
          ],
          if (session.status == HifzArzStatus.pending) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton(
                  key: Key('approve_arz_btn_${session.id}'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    foregroundColor: Colors.white,
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: onApprove,
                  child: const Text('✓ Onaylandı', style: TextStyle(fontSize: 11.5)),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                  onPressed: onNeedsReview,
                  child: const Text('↺ Tekrar', style: TextStyle(fontSize: 11.5)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniMetric({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
      ],
    );
  }
}
