import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../data/models/player_progress.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../../data/models/shop_item.dart';
import '../../../monetization/state/monetization_controller.dart';
import '../../../progress/state/progress_controller.dart';
import '../widgets/editorial_share_card.dart';

export '../widgets/editorial_share_card.dart' show ShareAspectFormat;

class QuoteShareStudioScreen extends ConsumerStatefulWidget {
  const QuoteShareStudioScreen({
    super.key,
    required this.level,
    this.dateLabel,
  });

  final PuzzleLevel level;
  final String? dateLabel;

  @override
  ConsumerState<QuoteShareStudioScreen> createState() =>
      _QuoteShareStudioScreenState();
}

class _QuoteShareStudioScreenState
    extends ConsumerState<QuoteShareStudioScreen> {
  final GlobalKey _repaintKey = GlobalKey();
  late String _activeThemeId;
  ShareAspectFormat _format = ShareAspectFormat.post4x5;
  bool _includeGlossary = false;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _activeThemeId =
        ref.read(progressControllerProvider).progress.selectedShareThemeId;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final progress =
        ref.watch(progressControllerProvider.select((s) => s.progress));
    final isPlusActive = ref.watch(
      monetizationControllerProvider.select((s) => s.entitlement.isPlusActive),
    );
    final controller = ref.read(progressControllerProvider.notifier);
    final activeSpec = ShopCatalog.shareThemeById(_activeThemeId);
    final fullSentence = widget.level.renderFullSentence();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kart Stüdyosu'),
        actions: [_CoinBadgeAction(coins: progress.coins, palette: palette)],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: SegmentedButton<ShareAspectFormat>(
              segments: const [
                ButtonSegment(
                  value: ShareAspectFormat.post4x5,
                  label: Text('4:5 Gönderi'),
                  icon: Icon(Icons.crop_portrait_rounded, size: 17),
                ),
                ButtonSegment(
                  value: ShareAspectFormat.story9x16,
                  label: Text('9:16 Hikâye'),
                  icon: Icon(Icons.smartphone_rounded, size: 17),
                ),
              ],
              selected: {_format},
              onSelectionChanged: (s) {
                if (s.isNotEmpty) setState(() => _format = s.first);
              },
            ),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                child: RepaintBoundary(
                  key: _repaintKey,
                  child: MagazineQuoteCard(
                    level: widget.level,
                    sentence: fullSentence,
                    spec: activeSpec,
                    aspectFormat: _format,
                    includeGlossary: _includeGlossary,
                    dateLabel: widget.dateLabel,
                  ),
                ),
              ),
            ),
          ),
          _StudioControlDock(
            progress: progress,
            isPlusActive: isPlusActive,
            activeThemeId: _activeThemeId,
            includeGlossary: _includeGlossary,
            isSharing: _isSharing,
            onThemeTap: (spec, owned) => _handleThemeTap(
              spec: spec,
              owned: owned,
              isPlusActive: isPlusActive,
              coins: progress.coins,
              controller: controller,
            ),
            onGlossaryChanged: (v) => setState(() => _includeGlossary = v),
            onCopyText: () => _copySentence(fullSentence),
            onSharePng: () => _sharePng(fullSentence),
          ),
        ],
      ),
    );
  }

  Future<void> _copySentence(String fullSentence) async {
    final shareText = '“$fullSentence”\n— ${widget.level.author}\n(Cühela)';
    await Clipboard.setData(ClipboardData(text: shareText));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Vecize metni kopyalandı')),
    );
  }

  Future<void> _handleThemeTap({
    required ShareCardThemeSpec spec,
    required bool owned,
    required bool isPlusActive,
    required int coins,
    required ProgressController controller,
  }) async {
    if (owned) {
      setState(() => _activeThemeId = spec.id);
      await controller.equipShopItem(spec.id, bypassLock: isPlusActive);
      return;
    }
    if (coins < spec.price) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${spec.title} için ${spec.price} puan gerekli.'),
        ),
      );
      return;
    }
    final ok = await controller.purchaseShopItem(spec.id);
    if (ok && mounted) {
      setState(() => _activeThemeId = spec.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${spec.title} teması açıldı!')),
      );
    }
  }

  Future<void> _sharePng(String fullSentence) async {
    setState(() => _isSharing = true);
    try {
      final boundary = _repaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final service = ref.read(quoteShareServiceProvider);
      await service.shareQuoteImage(
        pngBytes: byteData.buffer.asUint8List(),
        fileName: 'cuhela_kart_${widget.level.id}.png',
        shareText: '“$fullSentence” — ${widget.level.author} | Cühela',
      );
    } on Exception catch (error) {
      debugPrint('Failed to render quote image: $error');
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }
}

class _CoinBadgeAction extends StatelessWidget {
  const _CoinBadgeAction({required this.coins, required this.palette});

  final int coins;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: palette.warmSoft,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.toll_rounded, size: 15, color: palette.warm),
              const SizedBox(width: 4),
              Text(
                '$coins',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: palette.warm,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudioControlDock extends StatelessWidget {
  const _StudioControlDock({
    required this.progress,
    required this.isPlusActive,
    required this.activeThemeId,
    required this.includeGlossary,
    required this.isSharing,
    required this.onThemeTap,
    required this.onGlossaryChanged,
    required this.onCopyText,
    required this.onSharePng,
  });

  final PlayerProgress progress;
  final bool isPlusActive;
  final String activeThemeId;
  final bool includeGlossary;
  final bool isSharing;
  final void Function(ShareCardThemeSpec spec, bool owned) onThemeTap;
  final ValueChanged<bool> onGlossaryChanged;
  final VoidCallback onCopyText;
  final VoidCallback onSharePng;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(
        18,
        12,
        18,
        14 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 62,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: ShopCatalog.shareThemes.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final spec = ShopCatalog.shareThemes[index];
                final owned =
                    isPlusActive || progress.ownedShopItemIds.contains(spec.id);
                return StudioThemeChip(
                  spec: spec,
                  owned: owned,
                  selected: activeThemeId == spec.id,
                  onTap: () => onThemeTap(spec, owned),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text('Kelime notlarını göster', style: theme.textTheme.bodyLarge),
            value: includeGlossary,
            onChanged: onGlossaryChanged,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onCopyText,
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Metni Kopyala'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TactileGameButton(
                  expanded: true,
                  compact: true,
                  color: palette.accent,
                  icon: isSharing ? Icons.hourglass_top_rounded : Icons.ios_share_rounded,
                  label: isSharing ? 'Hazırlanıyor...' : 'Görsel Paylaş',
                  onPressed: isSharing ? null : onSharePng,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
