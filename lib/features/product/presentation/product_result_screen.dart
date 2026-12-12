import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../crowdsource/presentation/crowdsource_dialog.dart';
import '../../kiler/presentation/widgets/kilerce_product_add_card.dart';
import '../../monetization/domain/subscription_service.dart';
import '../../scoring/presentation/transparent_score_card.dart';
import '../../social_share/presentation/social_share_card.dart';
import '../../taklit_tagsis/presentation/taklit_tagsis_screen.dart';
import '../domain/alternative_recommendation_engine.dart';
import '../domain/product_analysis_coordinator.dart';
import 'widgets/market_nutrition_section.dart';
import 'widgets/product_additives_and_ai_section.dart';
import 'widgets/product_ai_summary_modal.dart';
import 'widgets/product_alternatives_carousel.dart';
import 'widgets/product_result_modals.dart';
import 'widgets/product_safety_alerts_section.dart';
import 'widgets/product_score_hero_section.dart';

/// Displays barcode/OCR product health scoring, safety alerts, nutrition facts, and alternatives.
class ProductResultScreen extends StatefulWidget {
  final String? barcode;
  final String? ingredientsOcrText;

  const ProductResultScreen({
    super.key,
    this.barcode,
    this.ingredientsOcrText,
  });

  @override
  State<ProductResultScreen> createState() => _ProductResultScreenState();
}

class _ProductResultScreenState extends State<ProductResultScreen> {
  bool _isLoading = true;
  ProductAnalysisData _data = const ProductAnalysisData();
  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;

  @override
  void initState() {
    super.initState();
    _analyzeProduct();
    _initBannerAd();
  }

  Future<void> _initBannerAd() async {
    final bool isPro = await SubscriptionService.instance.isPremium();
    if (isPro) return;

    _bannerAd = BannerAd(
      adUnitId: SubscriptionService.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (mounted) setState(() => _isBannerAdLoaded = true);
        },
        onAdFailedToLoad: (ad, error) => ad.dispose(),
      ),
    );
    _bannerAd?.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  Future<void> _analyzeProduct() async {
    setState(() => _isLoading = true);
    final result = await ProductAnalysisCoordinator.analyzeProduct(
      barcode: widget.barcode,
      ingredientsOcrText: widget.ingredientsOcrText,
    );
    if (!mounted) return;
    setState(() {
      _data = result;
      _isLoading = false;
    });
  }

  Future<void> _quickSnapIngredientsAndScore() async {
    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final XFile? photo = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (photo == null || !mounted) return;
      setState(() => _isLoading = true);

      final RecognizedText recognizedText =
          await textRecognizer.processImage(InputImage.fromFilePath(photo.path));
      final String rawText = recognizedText.text.trim();
      if (rawText.isEmpty || rawText.length < 10) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        _showSnackBar(
          'Fotoğrafta net bir içindekiler metni okunamadı. Lütfen tekrar deneyin.',
          context.accentWarm,
        );
        return;
      }

      final outcome = await ProductAnalysisCoordinator.scoreAndPersistQuickSnap(
        barcode: widget.barcode,
        rawText: rawText,
        currentData: _data,
      );
      if (!mounted) return;
      setState(() {
        _data = outcome.data;
        _isLoading = false;
      });
      _showSnackBar(
        outcome.rewardMessage,
        context.accentPrimary,
        duration: const Duration(seconds: 4),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnackBar('Fotoğraf tarama hatası: $e', context.accentDanger);
    } finally {
      await textRecognizer.close();
    }
  }

  void _showSnackBar(
    String message,
    Color color, {
    Duration duration = const Duration(seconds: 3),
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color, duration: duration),
    );
  }

  Future<void> _openContributionModal({bool includeUndefinedBrandCheck = true}) async {
    await CrowdsourceDialog.showProductContributionModal(
      context,
      initialBarcode: widget.barcode,
      prefilledProductName:
          _data.productName.contains('Barkodlu Ürün') ? null : _data.productName,
      prefilledBrand: _data.brand.contains('Bilinmeyen Marka') ||
              (includeUndefinedBrandCheck &&
                  _data.brand.contains('Doğrulanmamış'))
          ? null
          : _data.brand,
    );
    await _analyzeProduct();
  }

  void _navigateToAlternativeProduct(AlternativeProduct alt) {
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductResultScreen(barcode: alt.barcode),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ürün Analizi'),
        actions: [
          IconButton(
            icon: Icon(Icons.gavel_outlined, color: textPrimary),
            tooltip: 'Taklit & Tağşiş Kara Liste',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TaklitTagsisScreen()),
            ),
          ),
          IconButton(
            icon: Icon(Icons.share_outlined, color: textPrimary),
            tooltip: 'Paylaş',
            onPressed: () {
              final score = _data.scoreResult;
              if (score == null) return;
              SocialShareCard.showShareModal(
                context,
                productName: _data.productName,
                organicScore: score.overallScore,
                verdict: score.ratingCategory,
                hazardsCount: _data.ocrResult?.additives.length ?? 0,
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(color: context.accentPrimary),
            )
          : _ProductResultBody(
              data: _data,
              barcode: widget.barcode,
              onTapScore: () {
                if (_data.scoreResult != null) {
                  showScoreCalculationModal(
                    context,
                    scoreResult: _data.scoreResult!,
                  );
                }
              },
              onQuickSnap: _quickSnapIngredientsAndScore,
              onOpenContribution: () => _openContributionModal(),
              onEditProduct: () =>
                  _openContributionModal(includeUndefinedBrandCheck: false),
              onSensitivityChanged: _analyzeProduct,
              onSelectAlternative: _navigateToAlternativeProduct,
              textSecondary: textSecondary,
            ),
      bottomNavigationBar: (_isBannerAdLoaded && _bannerAd != null)
          ? SizedBox(
              width: _bannerAd!.size.width.toDouble(),
              height: _bannerAd!.size.height.toDouble(),
              child: Center(child: AdWidget(ad: _bannerAd!)),
            )
          : null,
    );
  }
}

class _ProductResultBody extends StatelessWidget {
  final ProductAnalysisData data;
  final String? barcode;
  final VoidCallback onTapScore;
  final VoidCallback onQuickSnap;
  final VoidCallback onOpenContribution;
  final VoidCallback onEditProduct;
  final VoidCallback onSensitivityChanged;
  final ValueChanged<AlternativeProduct> onSelectAlternative;
  final Color textSecondary;

  const _ProductResultBody({
    required this.data,
    required this.barcode,
    required this.onTapScore,
    required this.onQuickSnap,
    required this.onOpenContribution,
    required this.onEditProduct,
    required this.onSensitivityChanged,
    required this.onSelectAlternative,
    required this.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    final snap = data.snapshotResponse;
    final score = data.scoreResult;
    final bool isLowScoreOrFlagged =
        (data.boycottInfo['status_flag'] == 'FLAGGED') ||
            (score != null && score.overallScore >= 0 && score.overallScore < 50);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProductHeaderAndScoreSection(
            brand: data.brand,
            productName: data.productName,
            scoreResult: score,
            onTapScore: onTapScore,
          ),
          if (data.isIncomplete) ...[
            const SizedBox(height: 14),
            ProductEnrichmentCard(
              onQuickSnap: onQuickSnap,
              onOpenContribution: onOpenContribution,
            ),
          ],
          if (score != null) ...[
            const SizedBox(height: 14),
            KilerceProductAddCard(
              barcode: barcode,
              productName: data.productName,
              brand: data.brand,
              healthScore: score.overallScore,
              netQuantity: snap?.netQuantity,
              marketChains: snap?.marketChains ?? const [],
            ),
            if (data.hasMarketMetadata)
              MarketNutritionSection(
                nutriments: snap!.nutriments,
                ingredientsText: snap.ingredientsText,
                marketChains: snap.marketChains,
                allergens: snap.allergens,
                netQuantity: snap.netQuantity,
                legalProducer: snap.legalProducer,
                referencePriceTry: snap.referencePriceTry,
              ),
            Semantics(
              header: true,
              label:
                  '${data.brand} ${data.productName} analiz skoru ${score.overallScore}',
              child: TransparentScoreCard(
                scoreResult: score,
                personalMatch: data.personalMatch,
                activeProfile: data.activeProfile,
                onSensitivityChanged: onSensitivityChanged,
              ),
            ),
          ],
          if (data.tagsisMatch != null)
            ProductTagsisAlertCard(tagsisMatch: data.tagsisMatch!),
          ProductBoycottCard(
            barcode: barcode,
            productName: data.productName,
            brand: data.brand,
            boycottInfo: data.boycottInfo,
          ),
          ProductProfileViolationsCard(violations: data.profileViolations),
          ProductAdditivesCard(ocrResult: data.ocrResult),
          if (snap != null)
            ProductAiSummaryCard(
              aiSummary: snap.aiSummary,
              isLowScoreOrFlagged: isLowScoreOrFlagged,
              onTap: () => showFullAiSummaryModal(
                context,
                snapshotResponse: snap,
                isLowScoreOrFlagged: isLowScoreOrFlagged,
              ),
            ),
          ProductAlternativesCarousel(
            recommendation:
                ProductAnalysisCoordinator.getCategoryRecommendations(data),
            onSelectAlternative: onSelectAlternative,
          ),
          const SizedBox(height: 18),
          Center(
            child: TextButton.icon(
              onPressed: onEditProduct,
              icon: Icon(Icons.edit_note, color: textSecondary),
              label: Text(
                'Ürün Bilgisini Düzenle',
                style: TextStyle(color: textSecondary, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
