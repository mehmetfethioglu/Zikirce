import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../family_profiles/domain/family_profile_engine.dart';
import '../../family_profiles/presentation/family_profiles_screen.dart';
import '../../monetization/domain/subscription_service.dart';
import '../../monetization/presentation/paywall_screen.dart';
import '../../product/presentation/product_result_screen.dart';
import '../../profile/domain/user_profile_service.dart';
import '../domain/scanner_catalog_repository.dart';
import 'widgets/scanner_camera_and_ocr_sheets.dart';
import 'widgets/scanner_catalog_modal.dart';
import 'widgets/scanner_hero_sections.dart';

class ScannerScreen extends StatefulWidget {
  final bool embeddedInHub;
  final VoidCallback? onOpenArenaTab;
  final VoidCallback? onOpenCharacterTab;

  const ScannerScreen({
    super.key,
    this.embeddedInHub = false,
    this.onOpenArenaTab,
    this.onOpenCharacterTab,
  });

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  FamilyProfile? _activeProfile;
  final TextEditingController _manualBarcodeController = TextEditingController();

  List<ShowcaseProduct> _showcaseProducts = [];
  int _selectedFilterIndex = 0;
  bool _isOcrProcessing = false;
  Map<String, int> _dbStats = const {
    'products': 0,
    'e_numbers': 0,
    'taklit_tagsis': 0,
    'boycott_brands': 0,
  };

  @override
  void initState() {
    super.initState();
    _loadActiveProfile();
    _loadShowcaseProducts();
    _loadDatabaseStats();
  }

  @override
  void dispose() {
    _manualBarcodeController.dispose();
    super.dispose();
  }

  Future<void> _loadDatabaseStats() async {
    try {
      final stats = await ScannerCatalogRepository.loadDatabaseStats();
      if (mounted) {
        setState(() => _dbStats = stats);
      }
    } catch (e) {
      debugPrint('ScannerScreen._loadDatabaseStats error: $e');
    }
  }

  Future<void> _loadShowcaseProducts() async {
    try {
      final list = await ScannerCatalogRepository.loadShowcaseProducts();
      if (mounted) {
        setState(() => _showcaseProducts = list);
      }
    } catch (e) {
      debugPrint('ScannerScreen._loadShowcaseProducts error: $e');
    }
  }

  Future<void> _loadActiveProfile() async {
    final profile = await FamilyProfileEngine.getActiveProfile();
    if (mounted) {
      setState(() => _activeProfile = profile);
    }
  }

  List<ShowcaseProduct> get _filteredShowcaseProducts {
    switch (_selectedFilterIndex) {
      case 0:
        return _showcaseProducts.where((p) => p.score >= 80).toList();
      case 1:
        return _showcaseProducts.where((p) => p.novaGroup == 1).toList();
      case 3:
        return _showcaseProducts.where((p) => p.score < 50).toList();
      default:
        return _showcaseProducts;
    }
  }

  Future<void> _scanIngredientLabelViaOcr(ImageSource source) async {
    setState(() => _isOcrProcessing = true);
    try {
      final rawText = await ScannerLabelOcrHelper.extractText(source);
      if (!mounted) return;
      setState(() => _isOcrProcessing = false);
      if (rawText == null) return;

      if (rawText.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Fotoğrafta okunabilir içindekiler metni tespit edilemedi.',
            ),
            backgroundColor: context.accentDanger,
          ),
        );
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProductResultScreen(
            barcode: 'OCR-${DateTime.now().millisecondsSinceEpoch % 100000}',
            ingredientsOcrText: rawText,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isOcrProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Etiket okuma hatası: $e'),
          backgroundColor: context.accentDanger,
        ),
      );
    }
  }

  void _openProductDetails(String barcode) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProductResultScreen(
          barcode: barcode,
          ingredientsOcrText: null,
        ),
      ),
    );
  }

  Future<void> _navigateToScanResult(String barcode) async {
    final bool canScan = await SubscriptionService.instance.canScan();
    if (!canScan) {
      if (mounted) {
        PaywallScreen.show(
          context,
          onScanGranted: () => _navigateToScanResult(barcode),
        );
      }
      return;
    }

    await SubscriptionService.instance.consumeScan();
    await UserProfileService.instance.recordScan(barcode: barcode);
    if (!mounted) return;
    setState(() {});
    _openProductDetails(barcode);
  }

  void _submitManualBarcode() {
    final val = _manualBarcodeController.text.trim();
    if (val.isNotEmpty) {
      _navigateToScanResult(val);
    }
  }

  Future<void> _handleProfileTap() async {
    if (widget.onOpenCharacterTab != null) {
      widget.onOpenCharacterTab!();
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const FamilyProfilesScreen()),
    );
    _loadActiveProfile();
  }

  @override
  Widget build(BuildContext context) {
    return ScannerMainContent(
      activeProfile: _activeProfile,
      manualBarcodeController: _manualBarcodeController,
      isOcrProcessing: _isOcrProcessing,
      dbStats: _dbStats,
      selectedFilterIndex: _selectedFilterIndex,
      filteredProducts: _filteredShowcaseProducts,
      onProfileTap: _handleProfileTap,
      onOpenCamera: () => showScannerCameraModal(
        context,
        onBarcodeDetected: _navigateToScanResult,
      ),
      onSubmitManualBarcode: _submitManualBarcode,
      onOpenOcrSheet: () => showScannerOcrSourceSheet(
        context,
        onPickSource: _scanIngredientLabelViaOcr,
      ),
      onOpenAllProductsModal: () => ScannerAllProductsCatalogModal.show(
        context,
        onSelectBarcode: _openProductDetails,
      ),
      onFilterChanged: (idx) => setState(() => _selectedFilterIndex = idx),
      onOpenProductDetails: _openProductDetails,
    );
  }
}
