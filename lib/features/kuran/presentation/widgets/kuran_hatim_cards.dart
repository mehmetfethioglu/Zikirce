import 'package:flutter/material.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/localization/app_localizations.dart';

String _formatLastReadLabel(DateTime? lastReadDate, AppLocalizations l10n) {
  if (lastReadDate == null) {
    return l10n.isTurkish ? 'Son okuma: Bugün' : 'Last read: Today';
  }
  final now = DateTime.now();
  final isToday = lastReadDate.year == now.year &&
      lastReadDate.month == now.month &&
      lastReadDate.day == now.day;
  if (isToday) {
    return l10n.isTurkish ? 'Son okuma: Bugün' : 'Last read: Today';
  }
  final yesterday = now.subtract(const Duration(days: 1));
  final isYesterday = lastReadDate.year == yesterday.year &&
      lastReadDate.month == yesterday.month &&
      lastReadDate.day == yesterday.day;
  if (isYesterday) {
    return l10n.isTurkish ? 'Son okuma: Dün' : 'Last read: Yesterday';
  }
  return l10n.isTurkish
      ? 'Son okuma: ${lastReadDate.day}.${lastReadDate.month.toString().padLeft(2, '0')}'
      : 'Last read: ${lastReadDate.month}/${lastReadDate.day}';
}

class ActiveHatimCard extends StatelessWidget {
  final Hatim hatim;
  final String title;
  final int currentPage;
  final int progressPercent;
  final int todayPages;
  final DateTime? lastReadDate;
  final Color accentColor;
  final VoidCallback onDetailTap;
  final VoidCallback onContinueTap;

  const ActiveHatimCard({
    super.key,
    required this.hatim,
    required this.title,
    required this.currentPage,
    required this.progressPercent,
    required this.todayPages,
    required this.lastReadDate,
    required this.accentColor,
    required this.onDetailTap,
    required this.onContinueTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lastReadText = _formatLastReadLabel(lastReadDate, l10n);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onDetailTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 160,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: accentColor,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _ActiveHatimHeader(label: l10n.quranPageHatimTracking),
              _ActiveHatimBody(
                title: title,
                currentPage: currentPage,
                todayPages: todayPages,
                lastReadText: lastReadText,
                isTr: l10n.isTurkish,
              ),
              _ActiveHatimProgressBar(progressPercent: progressPercent),
              _ActiveHatimContinueButton(
                label: l10n.quranPageContinue,
                accentColor: accentColor,
                onTap: onContinueTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveHatimHeader extends StatelessWidget {
  final String label;

  const _ActiveHatimHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text('👤', style: TextStyle(fontSize: 14)),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            color: Color(0xFFE0EBE7),
          ),
        ),
      ],
    );
  }
}

class _ActiveHatimBody extends StatelessWidget {
  final String title;
  final int currentPage;
  final int todayPages;
  final String lastReadText;
  final bool isTr;

  const _ActiveHatimBody({
    required this.title,
    required this.currentPage,
    required this.todayPages,
    required this.lastReadText,
    required this.isTr,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          isTr ? '$currentPage. Sayfa' : 'Page $currentPage',
          style: const TextStyle(fontSize: 10, color: Color(0xFFE0EBE7)),
        ),
        const SizedBox(height: 1),
        Text(
          isTr ? 'Bugün: $todayPages sayfa' : 'Today: $todayPages pages',
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          lastReadText,
          style: const TextStyle(fontSize: 8.5, color: Color(0xFFE0EBE7)),
        ),
      ],
    );
  }
}

class _ActiveHatimProgressBar extends StatelessWidget {
  final int progressPercent;

  const _ActiveHatimProgressBar({required this.progressPercent});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: (progressPercent / 100.0).clamp(0.01, 1.0),
              minHeight: 4,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '%$progressPercent',
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _ActiveHatimContinueButton extends StatelessWidget {
  final String label;
  final Color accentColor;
  final VoidCallback onTap;

  const _ActiveHatimContinueButton({
    required this.label,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 5),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.arrow_forward_rounded, size: 11, color: accentColor),
            ],
          ),
        ),
      ),
    );
  }
}
