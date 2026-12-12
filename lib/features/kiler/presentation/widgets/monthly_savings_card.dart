import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/waste_savings_service.dart';

/// Reactive monthly food-waste savings and rescued-item card backed by [WasteSavingsService].
class MonthlySavingsCard extends StatelessWidget {
  final bool compact;

  const MonthlySavingsCard({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MonthlySavingsSnapshot>(
      valueListenable: WasteSavingsService.instance,
      builder: (context, snapshot, _) {
        if (snapshot.rescuedItemCount <= 0) {
          return _EmptySavingsBanner(compact: compact);
        }
        return _ActiveSavingsBanner(snapshot: snapshot, compact: compact);
      },
    );
  }
}

class _EmptySavingsBanner extends StatelessWidget {
  final bool compact;

  const _EmptySavingsBanner({required this.compact});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 14,
        vertical: compact ? 10 : 12,
      ),
      decoration: BioMinimalUi.cardDecoration(
        context,
        fillColor: context.pastelSageTint,
        accentBorder: AppColors.primaryEmerald.withValues(alpha: 0.25),
        radius: 16,
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: context.surfaceColor,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.savings_outlined,
              size: 18,
              color: AppColors.primaryEmerald,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'İsraf Kurtarma Sayacın Hazır 🌿',
                  style: TextStyle(
                    color: context.textPrimaryColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Tazeliği yaklaşan ürünleri tükettikçe aylık ₺ tasarrufun burada birikir.',
                  style: TextStyle(
                    color: context.textSecondaryColor,
                    fontSize: 11.5,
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

class _ActiveSavingsBanner extends StatelessWidget {
  final MonthlySavingsSnapshot snapshot;
  final bool compact;

  const _ActiveSavingsBanner({
    required this.snapshot,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BioMinimalUi.cardDecoration(
        context,
        fillColor: context.pastelSageTint,
        accentBorder: AppColors.primaryEmerald.withValues(alpha: 0.35),
        radius: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SavingsHeaderRow(snapshot: snapshot),
          if (!compact && snapshot.recentRescuedNames.isNotEmpty) ...[
            const SizedBox(height: 10),
            _RescuedNamesWrap(names: snapshot.recentRescuedNames),
          ],
        ],
      ),
    );
  }
}

class _SavingsHeaderRow extends StatelessWidget {
  final MonthlySavingsSnapshot snapshot;

  const _SavingsHeaderRow({required this.snapshot});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: context.surfaceColor,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.savings_rounded,
            size: 20,
            color: AppColors.primaryEmerald,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bu Ay Tahmini ~₺${snapshot.totalSavedTl} Tasarruf',
                style: TextStyle(
                  color: context.textPrimaryColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${snapshot.rescuedItemCount} ürün ziyan olmadan değerlendirildi 🌿',
                style: TextStyle(
                  color: context.textSecondaryColor,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: () =>
              Share.share(WasteSavingsService.instance.buildShareSummary()),
          icon: const Icon(Icons.share_rounded, size: 15),
          label: const Text(
            'Paylaş',
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primaryEmerald,
            side: BorderSide(
              color: AppColors.primaryEmerald.withValues(alpha: 0.45),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            minimumSize: const Size(0, 32),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    );
  }
}

class _RescuedNamesWrap extends StatelessWidget {
  final List<String> names;

  const _RescuedNamesWrap({required this.names});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: names
          .map(
            (name) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '✓ $name',
                style: TextStyle(
                  color: context.textPrimaryColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}
