import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../core/widgets/modern_popup_dialog.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../domain/monetization_models.dart';
import '../../state/monetization_controller.dart';

Future<void> showCuhelaPlusSheet(BuildContext context) {
  return showModernPopup<void>(
    context: context,
    builder: (_) => const CuhelaPlusSheet(),
  );
}

class AtelierPlusBanner extends StatelessWidget {
  const AtelierPlusBanner({
    super.key,
    required this.isPlusActive,
    required this.onOpenPlus,
  });

  final bool isPlusActive;
  final VoidCallback onOpenPlus;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GameTactileCard(
      padding: const EdgeInsets.all(14),
      color: palette.arenaGold.withValues(alpha: 0.25),
      borderColor: palette.inkOutline,
      borderRadius: 18,
      elevationDepth: 3,
      child: Row(
        children: [
          Icon(Icons.workspace_premium_rounded, color: palette.coral, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPlusActive ? 'Cühela Plus Aktif' : 'Cühela Plus & Akçe',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: palette.ink,
                  ),
                ),
                Text(
                  isPlusActive
                      ? 'Tüm külliyat ve temalar açık'
                      : 'Tüm eserleri aç veya +500 Akçe edin',
                  style: TextStyle(fontSize: 11.5, color: palette.inkMuted),
                ),
              ],
            ),
          ),
          TactileGameButton(
            compact: true,
            color: palette.coral,
            label: isPlusActive ? 'Planım' : 'İncele',
            onPressed: onOpenPlus,
          ),
        ],
      ),
    );
  }
}

class CuhelaPlusSheet extends ConsumerWidget {
  const CuhelaPlusSheet({super.key});

  static const List<String> _perks = [
    'Seçili eserlerin sesli kelimelerini çevrimdışı indir (5.840 ses)',
    'SM-2 Akıllı Tekrar & 10 soruluk Zayıf Kelime Kampı',
    'Tüm 23 Risale-i Nur Külliyatı eseri & özel hat/tezhip temaları',
    'Her oturumda ekstra süre/ipucu ve reklamsız destekçi deneyimi',
  ];

  String _expiryLabel(CuhelaEntitlementState ent) {
    if (!ent.isPlusActive) return 'Tüm külliyat & çevrimdışı ses paketi';
    final exp = ent.expiresAtEpochMs;
    if (exp == null) return 'Ömür Boyu Plus Aktif';
    final dt = DateTime.fromMillisecondsSinceEpoch(exp);
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    return '$dd.$mm.${dt.year} tarihine kadar aktif';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final monState = ref.watch(monetizationControllerProvider);
    final controller = ref.read(monetizationControllerProvider.notifier);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: BoxDecoration(
        color: palette.canvas,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: palette.inkOutline, width: 1.6),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PlusSheetBanner(
            isActive: monState.entitlement.isPlusActive,
            subtitle: _expiryLabel(monState.entitlement),
          ),
          Flexible(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
              shrinkWrap: true,
              children: [
                for (final perk in _perks) _PerkLine(text: perk, palette: palette),
                const SizedBox(height: 12),
                for (final tier in CuhelaPlanTier.values) ...[
                  _PlanOptionTile(
                    tier: tier,
                    priceLabel: controller.priceFor(tier),
                    isBusy: monState.isBusy,
                    isActivePlan: monState.entitlement.activePlanId == tier.sku,
                    onTap: () => _handlePurchase(context, ref, controller, tier),
                  ),
                  const SizedBox(height: 8),
                ],
                if (monState.statusMessage != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    monState.statusMessage!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: palette.accent,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: monState.isBusy
                      ? null
                      : () => _handleRestore(context, controller),
                  icon: const Icon(Icons.restore_rounded, size: 17),
                  label: const Text('Satın Alımları Geri Yükle'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handlePurchase(
    BuildContext context,
    WidgetRef ref,
    MonetizationController controller,
    CuhelaPlanTier tier,
  ) async {
    final res = await controller.purchase(tier);
    if (res.success) {
      ref.read(telemetryServiceProvider).track('plus_purchase', {
        'sku': tier.sku,
        'coinsGranted': res.coinsGranted,
      });
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res.message)),
    );
  }

  Future<void> _handleRestore(
    BuildContext context,
    MonetizationController controller,
  ) async {
    final res = await controller.restorePurchases();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res.message)),
    );
  }
}

class _PlusSheetBanner extends StatelessWidget {
  const _PlusSheetBanner({required this.isActive, required this.subtitle});

  final bool isActive;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return CurvedArenaHeader(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
      curveHeight: 16,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.inkOutline, width: 1.5),
            ),
            child: Icon(Icons.workspace_premium_rounded, color: palette.coral, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isActive ? 'Cühela Plus Aktif' : 'Cühela Plus & Akçe',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: palette.inkOutline,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: palette.inkOutline.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          GameKeycapButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: Icons.close_rounded,
            size: 38,
          ),
        ],
      ),
    );
  }
}

class _PerkLine extends StatelessWidget {
  const _PerkLine({required this.text, required this.palette});

  final String text;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Icon(Icons.check_circle_rounded, size: 17, color: palette.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: palette.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanOptionTile extends StatelessWidget {
  const _PlanOptionTile({
    required this.tier,
    required this.priceLabel,
    required this.isBusy,
    required this.isActivePlan,
    required this.onTap,
  });

  final CuhelaPlanTier tier;
  final String priceLabel;
  final bool isBusy;
  final bool isActivePlan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final highlight = tier == CuhelaPlanTier.yearly || isActivePlan;
    return GameTactileCard(
      padding: const EdgeInsets.all(13),
      color: highlight ? palette.warmSoft : palette.surface,
      borderColor: highlight ? palette.inkOutline : palette.border,
      borderRadius: 16,
      elevationDepth: 2.5,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      tier.title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: palette.ink,
                      ),
                    ),
                    if (tier.badge != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: tier.isConsumable ? palette.accent : palette.coral,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          tier.badge!,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  tier.subtitle,
                  style: TextStyle(fontSize: 11.5, color: palette.inkMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TactileGameButton(
            compact: true,
            color: isActivePlan ? palette.accent : palette.coral,
            label: isActivePlan ? 'Aktif' : priceLabel,
            onPressed: isBusy || isActivePlan ? null : onTap,
          ),
        ],
      ),
    );
  }
}
