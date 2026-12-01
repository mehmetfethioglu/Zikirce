import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/haptic_service.dart';
import '../../data/tilavet_secdesi_data.dart';
import '../../providers/tilavet_secdesi_provider.dart';

class TilavetSecdesiHeader extends StatelessWidget {
  final TilavetSecdeItem? initialSecdeItem;
  final Color emeraldGreen;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color goldAccent;
  final VoidCallback onClose;

  const TilavetSecdesiHeader({
    super.key,
    required this.initialSecdeItem,
    required this.emeraldGreen,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.goldAccent,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 16, 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: emeraldGreen.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Text('🕌', style: TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tilâvet Secdesi Rehberi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: primaryTextColor,
                  ),
                ),
                if (initialSecdeItem != null)
                  Text(
                    '${initialSecdeItem!.no}. Secde Âyeti: ${initialSecdeItem!.sureName} ${initialSecdeItem!.ayetId}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: goldAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else
                  Text(
                    'Hükmü, Yapılışı & 14 Secde Âyeti',
                    style: TextStyle(fontSize: 12.5, color: secondaryTextColor),
                  ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close_rounded, color: secondaryTextColor),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

class TilavetActiveSecdeAlert extends StatelessWidget {
  final int page;
  final bool isDark;
  final Color emeraldGreen;

  const TilavetActiveSecdeAlert({
    super.key,
    required this.page,
    required this.isDark,
    required this.emeraldGreen,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A332B) : const Color(0xFFE8F5E9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: emeraldGreen.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: emeraldGreen, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Okuduğunuz sayfada ($page. Sayfa) tilâvet secdesi âyeti yer almaktadır.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: isDark ? const Color(0xFFD6F5E3) : const Color(0xFF1B5E20),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TilavetSecdesiDebtBar extends ConsumerWidget {
  final int debt;
  final bool isDark;
  final Color emeraldGreen;

  const TilavetSecdesiDebtBar({
    super.key,
    required this.debt,
    required this.isDark,
    required this.emeraldGreen,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E222A) : Colors.white,
        border: Border(
          top: BorderSide(
            color:
                isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.08),
          ),
        ),
      ),
      child: Row(
        children: [
          _SecdeDebtBadge(debt: debt, isDark: isDark, emeraldGreen: emeraldGreen),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: emeraldGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                    label: const Text(
                      'Secdeyi Eda Ettim (-1)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: () {
                      HapticService.targetReached();
                      ref.read(tilavetSecdesiDebtProvider.notifier).decrementDebt(1);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Row(
                            children: [
                              Text('✨ ', style: TextStyle(fontSize: 16)),
                              Expanded(
                                child: Text(
                                  'Tilâvet secdesi eda edildi olarak güncellendi. Allah kabul etsin.',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                          backgroundColor: emeraldGreen,
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    side: BorderSide(
                      color: isDark ? Colors.white24 : Colors.black26,
                    ),
                  ),
                  onPressed: () {
                    HapticService.selectionClick();
                    ref.read(tilavetSecdesiDebtProvider.notifier).incrementDebt(1);
                  },
                  child: const Text(
                    '+1 Borç',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SecdeDebtBadge extends StatelessWidget {
  final int debt;
  final bool isDark;
  final Color emeraldGreen;

  const _SecdeDebtBadge({
    required this.debt,
    required this.isDark,
    required this.emeraldGreen,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: debt > 0
            ? (isDark ? const Color(0xFF382312) : const Color(0xFFFFF3E0))
            : (isDark ? const Color(0xFF152A22) : const Color(0xFFE8F5E9)),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: debt > 0 ? const Color(0xFFE65100) : emeraldGreen,
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$debt',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: debt > 0 ? const Color(0xFFFF9800) : emeraldGreen,
            ),
          ),
          Text(
            'Secde Borcu',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
