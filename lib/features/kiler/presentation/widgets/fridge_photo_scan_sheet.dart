import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../monetization/presentation/paywall_screen.dart';
import '../../domain/fridge_photo_scan_service.dart';
import '../../domain/kiler_service.dart';

/// Modal bottom sheet for recognizing multiple pantry items from a refrigerator photo.
class FridgePhotoScanSheet extends StatefulWidget {
  final Future<void> Function(ImageSource source)? onCustomCapture;
  final List<FridgeDetectedDraft>? initialDrafts;

  const FridgePhotoScanSheet({super.key, this.onCustomCapture, this.initialDrafts});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const FridgePhotoScanSheet(),
    );
  }

  @override
  State<FridgePhotoScanSheet> createState() => _FridgePhotoScanSheetState();
}

class _FridgePhotoScanSheetState extends State<FridgePhotoScanSheet> {
  late List<FridgeDetectedDraft> _drafts;
  bool _isAnalyzing = false;
  bool _isSaving = false;
  bool _requiresPro = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _drafts = List<FridgeDetectedDraft>.from(widget.initialDrafts ?? const []);
  }

  Future<void> _pickAndScan(ImageSource source) async {
    if (_isAnalyzing) return;
    if (widget.onCustomCapture != null) {
      await widget.onCustomCapture!(source);
      return;
    }
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 80,
    );
    if (file == null || !mounted) return;
    setState(() {
      _isAnalyzing = true;
      _requiresPro = false;
      _statusMessage = null;
    });

    final bytes = await file.readAsBytes();
    final res = await FridgePhotoScanService.instance.analyzePhoto(bytes);
    if (!mounted) return;
    setState(() {
      _isAnalyzing = false;
      _drafts = res.items;
      _requiresPro = res.requiresProUpgrade;
      _statusMessage = res.message;
    });
  }

  Future<void> _addSelectedToPantry() async {
    final chosen = _drafts.where((d) => d.selected).map((d) => d.draft).toList();
    if (chosen.isEmpty || _isSaving) return;
    setState(() => _isSaving = true);
    final added = await KilerService.instance.addBatchDraftItems(chosen);
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ ${added > 0 ? added : chosen.length} ürün dolabından kilere eklendi!'),
        backgroundColor: AppColors.primaryEmerald,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedCount = _drafts.where((d) => d.selected).length;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FridgeSheetHeader(onClose: () => Navigator.of(context).pop()),
          if (_statusMessage != null) ...[
            const SizedBox(height: 10),
            _FridgeStatusBanner(message: _statusMessage!, highlightWarm: _requiresPro),
          ],
          const SizedBox(height: 14),
          if (_isAnalyzing)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(color: AppColors.primaryEmerald),
                    SizedBox(height: 12),
                    Text('Dolabındaki ürünler tanınıyor... ✨', style: TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            )
          else if (_drafts.isEmpty)
            _FridgeSourcePickerView(
              requiresPro: _requiresPro,
              onPickCamera: () => _pickAndScan(ImageSource.camera),
              onPickGallery: () => _pickAndScan(ImageSource.gallery),
              onOpenPaywall: () {
                Navigator.of(context).pop();
                PaywallScreen.show(context);
              },
            )
          else
            Flexible(
              child: _FridgeResultsBody(
                drafts: _drafts,
                selectedCount: selectedCount,
                isSaving: _isSaving,
                onToggle: (idx, val) => setState(() => _drafts[idx] = _drafts[idx].copyWith(selected: val)),
                onRescan: () => setState(() {
                  _drafts = [];
                  _statusMessage = null;
                }),
                onSave: _addSelectedToPantry,
              ),
            ),
        ],
      ),
    );
  }
}

class _FridgeResultsBody extends StatelessWidget {
  final List<FridgeDetectedDraft> drafts;
  final int selectedCount;
  final bool isSaving;
  final void Function(int idx, bool val) onToggle;
  final VoidCallback onRescan;
  final VoidCallback onSave;

  const _FridgeResultsBody({
    required this.drafts,
    required this.selectedCount,
    required this.isSaving,
    required this.onToggle,
    required this.onRescan,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: drafts.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (_, idx) {
              final item = drafts[idx];
              final confPct = (item.confidence * 100).round();
              return Material(
                color: context.subtleSurfaceColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: item.selected ? AppColors.primaryEmerald.withValues(alpha: 0.45) : context.cardBorderColor,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: CheckboxListTile(
                  value: item.selected,
                  activeColor: AppColors.primaryEmerald,
                  onChanged: (val) => onToggle(idx, val ?? false),
                  title: Text(
                    '${item.draft.emoji} ${item.draft.name}',
                    style: TextStyle(color: context.textPrimaryColor, fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  subtitle: Text(
                    '${item.draft.unitLabel} · ${item.draft.storageZone.label} · %$confPct güven',
                    style: TextStyle(color: context.textSecondaryColor, fontSize: 11.5),
                  ),
                  dense: true,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            OutlinedButton(onPressed: isSaving ? null : onRescan, child: const Text('Yeniden Çek')),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: (selectedCount == 0 || isSaving) ? null : onSave,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryEmerald, foregroundColor: Colors.white),
                icon: const Icon(Icons.check_rounded),
                label: Text(
                  isSaving ? 'Ekleniyor...' : 'Seçilenleri Kilere Ekle ($selectedCount)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FridgeSheetHeader extends StatelessWidget {
  final VoidCallback onClose;
  const _FridgeSheetHeader({required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.kitchen_rounded, color: AppColors.primaryEmerald, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Buzdolabı Fotoğrafıyla Ekle ✨', style: TextStyle(color: context.textPrimaryColor, fontSize: 16, fontWeight: FontWeight.w800)),
              Text('Dolap fotoğrafını çek, içindekileri tek dokunuşla kilere ekleyelim.', style: TextStyle(color: context.textSecondaryColor, fontSize: 11.5)),
            ],
          ),
        ),
        IconButton(onPressed: onClose, icon: const Icon(Icons.close_rounded)),
      ],
    );
  }
}

class _FridgeStatusBanner extends StatelessWidget {
  final String message;
  final bool highlightWarm;
  const _FridgeStatusBanner({required this.message, required this.highlightWarm});

  @override
  Widget build(BuildContext context) {
    final color = highlightWarm ? AppColors.cautionGold : AppColors.primaryEmerald;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(message, style: TextStyle(color: context.textPrimaryColor, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class _FridgeSourcePickerView extends StatelessWidget {
  final bool requiresPro;
  final VoidCallback onPickCamera;
  final VoidCallback onPickGallery;
  final VoidCallback onOpenPaywall;

  const _FridgeSourcePickerView({
    required this.requiresPro,
    required this.onPickCamera,
    required this.onPickGallery,
    required this.onOpenPaywall,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: onPickCamera,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryEmerald, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                icon: const Icon(Icons.photo_camera_rounded),
                label: const Text('Kamerayla Çek', maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onPickGallery,
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                icon: const Icon(Icons.photo_library_rounded),
                label: const Text('Galeriden Seç', maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
        ),
        if (requiresPro) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onOpenPaywall,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.cautionGold, foregroundColor: Colors.white),
              icon: const Icon(Icons.workspace_premium_rounded),
              label: const Text('Kilerce Pro ile Sınırsız Tara'),
            ),
          ),
        ],
      ],
    );
  }
}
