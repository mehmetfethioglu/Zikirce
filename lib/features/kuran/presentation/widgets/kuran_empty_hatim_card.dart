import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';

class EmptyHatimCard extends StatelessWidget {
  final VoidCallback onCreateTap;

  const EmptyHatimCard({super.key, required this.onCreateTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onCreateTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 160,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF2D7D76),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2D7D76).withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Text('🕌', style: TextStyle(fontSize: 15)),
                  const SizedBox(width: 6),
                  Text(
                    l10n.quranPageHatimTracking,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFE0EBE7),
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.quranPageNoActiveHatim,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.quranPageStartNew,
                    style:
                        const TextStyle(fontSize: 10, color: Color(0xFFE0EBE7)),
                  ),
                ],
              ),
              _EmptyHatimStartPill(
                label: l10n.quranPageStart,
                onTap: onCreateTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyHatimStartPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _EmptyHatimStartPill({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D7D76),
                ),
              ),
              const SizedBox(width: 3),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 11,
                color: Color(0xFF2D7D76),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
