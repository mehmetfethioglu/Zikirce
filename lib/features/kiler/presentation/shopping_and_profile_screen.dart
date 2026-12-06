import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../monetization/domain/subscription_service.dart';
import '../domain/expiry_reminder_service.dart';
import '../domain/kiler_service.dart';
import 'widgets/shopping_hub_sections.dart';
import 'widgets/shopping_item_tile.dart';

class ShoppingAndProfileScreen extends StatefulWidget {
  const ShoppingAndProfileScreen({super.key});

  @override
  State<ShoppingAndProfileScreen> createState() =>
      _ShoppingAndProfileScreenState();
}

class _ShoppingAndProfileScreenState extends State<ShoppingAndProfileScreen> {
  final TextEditingController _addController = TextEditingController();
  bool _sktRemindersEnabled = true;
  bool _isPro = false;
  int _adProgress = 0;

  @override
  void initState() {
    super.initState();
    _loadPrefsAndPro();
  }

  Future<void> _loadPrefsAndPro() async {
    final results = await Future.wait<dynamic>([
      ExpiryReminderService.instance.isEnabled(),
      SubscriptionService.instance.isAdFree(),
      SubscriptionService.instance.getRewardAdProgress(),
    ]);
    if (mounted) {
      setState(() {
        _sktRemindersEnabled = results[0] as bool;
        _isPro = results[1] as bool;
        _adProgress = results[2] as int;
      });
    }
  }

  @override
  void dispose() {
    _addController.dispose();
    super.dispose();
  }

  Future<void> _handleAddShoppingItem() async {
    final text = _addController.text.trim();
    if (text.isEmpty) return;

    await KilerService.instance.addShoppingItem(
      name: text,
      sourceNote: 'Alışveriş listesine eklendi',
    );
    _addController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;

    return ValueListenableBuilder<KilerState>(
      valueListenable: KilerService.instance,
      builder: (context, kilerState, _) {
        final items = kilerState.shoppingItems;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BioMinimalUi.cardDecoration(context, radius: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primaryEmerald.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.shopping_cart_checkout_rounded,
                          color: AppColors.primaryEmerald,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Akıllı Alışveriş & Eksikler Listesi',
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Dolapta bitenler ve tarif eksikleri burada toplanır. Aldığınız ürünü tek dokunuşla kilere aktarın!',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _addController,
                          onSubmitted: (_) => _handleAddShoppingItem(),
                          style: TextStyle(color: textPrimary, fontSize: 13.5),
                          decoration: InputDecoration(
                            hintText: 'Alınacak ürün ekle (örn. Zeytinyağı, Süt)...',
                            hintStyle: TextStyle(
                              color: textSecondary,
                              fontSize: 12.5,
                            ),
                            filled: true,
                            fillColor: context.subtleSurfaceColor,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _handleAddShoppingItem,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryEmerald,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 13,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Ekle',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (items.isEmpty)
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BioMinimalUi.cardDecoration(context, radius: 18),
                child: Column(
                  children: [
                    const Text('🛍️', style: TextStyle(fontSize: 34)),
                    const SizedBox(height: 8),
                    Text(
                      'Alışveriş listeniz şu an boş',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kilerde biten ürünler veya yemek tariflerindeki eksik malzemeler otomatik olarak buraya eklenir.',
                      style: TextStyle(color: textSecondary, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else
              ...items.map((item) => ShoppingItemTile(item: item)),
            const SizedBox(height: 20),
            ShoppingHubToolsSection(
              pantryCount: kilerState.pantryItems.length,
              rescueCount: kilerState.rescueCandidateItems.length,
              isPro: _isPro,
              adProgress: _adProgress,
              sktRemindersEnabled: _sktRemindersEnabled,
              onRefreshPrefs: () {
                if (mounted) _loadPrefsAndPro();
              },
              onToggleSktReminders: (val) async {
                setState(() => _sktRemindersEnabled = val);
                await ExpiryReminderService.instance.setEnabled(val);
                if (val) {
                  await ExpiryReminderService.instance.triggerNow();
                }
              },
            ),
          ],
        );
      },
    );
  }
}
