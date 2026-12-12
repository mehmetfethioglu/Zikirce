import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../crowdsource/presentation/boycott_report_dialog.dart';
import '../../../family_profiles/domain/family_profile_engine.dart';
import '../../../taklit_tagsis/domain/taklit_tagsis_service.dart';
import '../../../taklit_tagsis/presentation/widgets/taklit_tagsis_detail_sheet.dart';

/// Ministry Taklit & Tağşiş alert banner linking to the full brand group report.
class ProductTagsisAlertCard extends StatelessWidget {
  final TaklitTagsisItem tagsisMatch;

  const ProductTagsisAlertCard({super.key, required this.tagsisMatch});

  @override
  Widget build(BuildContext context) {
    final bool isHazard = tagsisMatch.isHealthHazard;
    final Color alertColor =
        isHazard ? context.accentDanger : context.accentWarm;
    final Color alertTint =
        isHazard ? context.pastelBlushTint : context.pastelPeachTint;

    return GestureDetector(
      onTap: () {
        final group = TaklitTagsisBrandGroup(
          brandName: tagsisMatch.brandName,
          companyName: tagsisMatch.companyName,
          primaryCategory: tagsisMatch.category,
          hasHealthHazard: isHazard,
          uniqueReasons: [tagsisMatch.cleanReason],
          products: [tagsisMatch],
          latestAnnouncedAt: tagsisMatch.announcedAt,
        );
        TaklitTagsisDetailSheet.show(context, group);
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BioMinimalUi.cardDecoration(
          context,
          fillColor: alertTint,
          accentBorder: alertColor.withValues(alpha: 0.4),
          radius: 18,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.gpp_maybe_rounded, color: alertColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isHazard
                        ? 'Sağlığı Tehlikeye Düşüren Gıda İkazı'
                        : 'Taklit ve Tağşiş İkazı',
                    style: TextStyle(
                      color: alertColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 18, color: alertColor),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Bakanlık Bulgusu: ${tagsisMatch.cleanReason}',
              style: TextStyle(
                color: context.textPrimaryColor,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Raporu gör ›',
              style: TextStyle(
                color: alertColor,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ethical & boycott status card with inline correction report modal trigger.
class ProductBoycottCard extends StatelessWidget {
  final String? barcode;
  final String productName;
  final String brand;
  final Map<String, String> boycottInfo;

  const ProductBoycottCard({
    super.key,
    required this.barcode,
    required this.productName,
    required this.brand,
    required this.boycottInfo,
  });

  @override
  Widget build(BuildContext context) {
    final status = boycottInfo['status_flag'] ?? 'CLEAR';
    final isFlagged = status == 'FLAGGED';
    final isCaution = status == 'CAUTION';

    void openReport() {
      BoycottReportDialog.show(
        context,
        barcode: barcode ?? '',
        productName: productName,
        brandName: brand,
        currentStatus: status,
      );
    }

    if (!isFlagged && !isCaution) {
      return _ClearBoycottRow(onReport: openReport);
    }
    return _FlaggedBoycottCard(
      isFlagged: isFlagged,
      reason: boycottInfo['reason'] ?? '',
      onReport: openReport,
    );
  }
}

class _ClearBoycottRow extends StatelessWidget {
  final VoidCallback onReport;

  const _ClearBoycottRow({required this.onReport});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: context.pastelSageTint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            color: context.accentPrimary,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Boykot kaydı yok',
              style: TextStyle(
                color: context.textPrimaryColor,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ),
          TextButton(
            onPressed: onReport,
            style: TextButton.styleFrom(
              foregroundColor: context.accentPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Bildir',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _FlaggedBoycottCard extends StatelessWidget {
  final bool isFlagged;
  final String reason;
  final VoidCallback onReport;

  const _FlaggedBoycottCard({
    required this.isFlagged,
    required this.reason,
    required this.onReport,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor = isFlagged ? context.accentDanger : context.accentWarm;
    final tintColor =
        isFlagged ? context.pastelBlushTint : context.pastelPeachTint;
    final statusTitle = isFlagged
        ? 'Boykot Kapsamında'
        : 'İnceleme Altında / Dolaylı Bağlantı';

    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BioMinimalUi.cardDecoration(
        context,
        fillColor: tintColor,
        accentBorder: accentColor.withValues(alpha: 0.38),
        radius: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isFlagged ? Icons.flag_rounded : Icons.warning_amber_rounded,
                color: accentColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      statusTitle,
                      style: TextStyle(
                        color: accentColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      reason,
                      style: TextStyle(
                        color: context.textPrimaryColor,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onReport,
              style: TextButton.styleFrom(
                foregroundColor: accentColor,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Hatalı durum bildir',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lists active family nutrition sensitivity violations detected for the product.
class ProductProfileViolationsCard extends StatelessWidget {
  final List<ProfileViolation> violations;

  const ProductProfileViolationsCard({super.key, required this.violations});

  @override
  Widget build(BuildContext context) {
    if (violations.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BioMinimalUi.cardDecoration(
        context,
        fillColor: context.pastelBlushTint,
        accentBorder: context.accentDanger.withValues(alpha: 0.4),
        radius: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.report_problem_rounded,
                color: context.accentDanger,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Aile Profili Uyarısı',
                style: TextStyle(
                  color: context.accentDanger,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...violations.map(
            (v) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text(
                '• ${v.title}: ${v.message}',
                style: TextStyle(color: context.textPrimaryColor, fontSize: 12.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
