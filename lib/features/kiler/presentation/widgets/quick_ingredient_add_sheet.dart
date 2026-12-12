import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/kiler_models.dart';
import '../../domain/kiler_service.dart';
import 'quick_ingredient_cart_and_templates.dart';
import 'quick_ingredient_input_controls.dart';

/// Multi-channel unbarcoded pantry intake sheet supporting natural-language
/// batch parsing, freshness presets, and one-tap starter home packs.
class QuickIngredientAddSheet extends StatefulWidget {
  final UnbarcodedSourceChannel? initialChannel;
  final Future<int> Function(List<DraftPantryAddition> drafts)? onBatchAdd;

  const QuickIngredientAddSheet({
    super.key,
    this.initialChannel,
    this.onBatchAdd,
  });

  static Future<void> show(
    BuildContext context, {
    UnbarcodedSourceChannel? initialChannel,
    Future<int> Function(List<DraftPantryAddition> drafts)? onBatchAdd,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuickIngredientAddSheet(
        initialChannel: initialChannel,
        onBatchAdd: onBatchAdd,
      ),
    );
  }

  @override
  State<QuickIngredientAddSheet> createState() =>
      _QuickIngredientAddSheetState();
}

class _QuickIngredientAddSheetState extends State<QuickIngredientAddSheet> {
  late UnbarcodedSourceChannel _selectedChannel;
  StorageZone? _overrideZone;
  QuickFreshnessPreset _freshnessPreset = QuickFreshnessPreset.standard;
  final TextEditingController _inputController = TextEditingController();
  final List<DraftPantryAddition> _draftCart = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedChannel =
        widget.initialChannel ?? UnbarcodedSourceChannel.manavPazar;
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  List<DraftPantryAddition> _computeLivePreview() {
    if (_inputController.text.trim().isEmpty) {
      return const <DraftPantryAddition>[];
    }
    return NaturalPantryInputParser.parseBatch(
      _inputController.text,
      fallbackChannel: _selectedChannel,
      overrideZone: _overrideZone,
    );
  }

  DraftPantryAddition _createDraftFromTemplate(QuickIngredientTemplate tpl) {
    return _freshnessPreset.buildTemplateDraft(
      tpl,
      overrideZone: _overrideZone,
      sourceChannel: _selectedChannel,
    );
  }

  void _upsertDraftIntoCart(DraftPantryAddition incoming) {
    final incomingLower = incoming.name.toLowerCase();
    final idx = _draftCart.indexWhere(
      (d) => d.tag == incoming.tag && d.name.toLowerCase() == incomingLower,
    );
    if (idx >= 0) {
      _draftCart[idx] = incoming;
    } else {
      _draftCart.add(incoming);
    }
  }

  void _handleNaturalInputSubmit() {
    final raw = _inputController.text.trim();
    if (raw.isEmpty) return;

    final parsed = NaturalPantryInputParser.parseBatch(
      raw,
      fallbackChannel: _selectedChannel,
      overrideZone: _overrideZone,
    );
    if (parsed.isEmpty) return;

    setState(() {
      for (final item in parsed) {
        _upsertDraftIntoCart(_freshnessPreset.applyToDraft(item, _overrideZone));
      }
      _inputController.clear();
    });
  }

  void _toggleTemplateSelection(QuickIngredientTemplate tpl) {
    setState(() {
      final existingIndex = _draftCart.indexWhere((d) => d.tag == tpl.tag);
      if (existingIndex >= 0) {
        _draftCart.removeAt(existingIndex);
      } else {
        _draftCart.add(_createDraftFromTemplate(tpl));
      }
    });
  }

  void _selectMissingStarterHomeItems(Set<String> existingTags) {
    final missingTemplates = MarketSourceRegistry.starterHomeTemplates()
        .where((tpl) => !existingTags.contains(tpl.tag))
        .toList();

    if (missingTemplates.isEmpty) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Tüm temel ev malzemeleri zaten dolabınızda!'),
          backgroundColor: AppColors.primaryEmerald,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() {
      for (final tpl in missingTemplates) {
        if (!_draftCart.any((d) => d.tag == tpl.tag)) {
          _draftCart.add(_createDraftFromTemplate(tpl));
        }
      }
    });
  }

  Future<void> _saveCartToPantry() async {
    if (_draftCart.isEmpty || _isSaving) return;

    setState(() => _isSaving = true);
    final drafts = List<DraftPantryAddition>.from(_draftCart);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final navigator = Navigator.of(context);

    try {
      int savedCount;
      if (widget.onBatchAdd != null) {
        savedCount = await widget.onBatchAdd!(drafts);
      } else {
        for (final draft in drafts) {
          await KilerService.instance.upsertPantryItem(draft.toPantryItem());
        }
        savedCount = drafts.length;
      }

      if (!mounted) return;
      navigator.pop();
      messenger?.clearSnackBars();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            '✅ ${savedCount > 0 ? savedCount : drafts.length} ürün kilere kaydedildi!',
          ),
          backgroundColor: AppColors.primaryEmerald,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger?.showSnackBar(
        SnackBar(
          content: Text('Ürünler kaydedilemedi: $e'),
          backgroundColor: AppColors.dangerRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final channelTemplates =
        MarketSourceRegistry.templatesForChannel(_selectedChannel);
    final livePreview = _computeLivePreview();
    final selectedTags = _draftCart.map((d) => d.tag).toSet();

    return QuickSheetContainerShell(
      child: ValueListenableBuilder<KilerState>(
        valueListenable: KilerService.instance,
        builder: (context, kilerState, _) {
          final existingTags = kilerState.availableTags;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const QuickSheetDragHandle(),
              const SizedBox(height: 10),
              QuickSheetTitleBar(onClose: () => Navigator.of(context).pop()),
              const SizedBox(height: 10),
              QuickSmartNaturalInputRow(
                controller: _inputController,
                onChanged: (_) => setState(() {}),
                onSubmit: _handleNaturalInputSubmit,
              ),
              if (livePreview.isNotEmpty) ...[
                const SizedBox(height: 6),
                QuickLiveParseHintLine(previewItems: livePreview),
              ],
              const SizedBox(height: 10),
              QuickChannelTabStrip(
                selectedChannel: _selectedChannel,
                onSelect: (c) => setState(() => _selectedChannel = c),
              ),
              const SizedBox(height: 6),
              QuickChannelSubtitle(channel: _selectedChannel),
              const SizedBox(height: 8),
              QuickFreshnessAndZoneControls(
                selectedFreshness: _freshnessPreset,
                overrideZone: _overrideZone,
                onFreshnessChanged: (p) => setState(() => _freshnessPreset = p),
                onZoneChanged: (z) => setState(() => _overrideZone = z),
              ),
              if (_selectedChannel ==
                  UnbarcodedSourceChannel.temelEvPaketi) ...[
                const SizedBox(height: 8),
                QuickStarterHomeButton(
                  onPressed: () => _selectMissingStarterHomeItems(existingTags),
                ),
              ],
              if (_draftCart.isNotEmpty) ...[
                const SizedBox(height: 8),
                QuickDraftCartPreviewStrip(
                  drafts: _draftCart,
                  onRemoveAt: (i) => setState(() => _draftCart.removeAt(i)),
                  onClearAll: () => setState(() => _draftCart.clear()),
                ),
              ],
              const SizedBox(height: 10),
              Expanded(
                child: QuickTemplateGridSection(
                  templates: channelTemplates,
                  existingTags: existingTags,
                  selectedTags: selectedTags,
                  selectedFreshness: _freshnessPreset,
                  overrideZone: _overrideZone,
                  onToggleTemplate: _toggleTemplateSelection,
                ),
              ),
              const SizedBox(height: 10),
              QuickSheetSaveFooter(
                draftCount: _draftCart.length,
                isSaving: _isSaving,
                onSave: _saveCartToPantry,
              ),
            ],
          );
        },
      ),
    );
  }
}
