import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../network/domain/offline_fallback_manager.dart';

/// Opens the full AI biochemistry summary and warnings bottom sheet.
void showFullAiSummaryModal(
  BuildContext context, {
  required ProductAnalysisResponse snapshotResponse,
  required bool isLowScoreOrFlagged,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _FullAiSummarySheet(
      snapshotResponse: snapshotResponse,
      isLowScoreOrFlagged: isLowScoreOrFlagged,
    ),
  );
}

class _FullAiSummarySheet extends StatelessWidget {
  final ProductAnalysisResponse snapshotResponse;
  final bool isLowScoreOrFlagged;

  const _FullAiSummarySheet({
    required this.snapshotResponse,
    required this.isLowScoreOrFlagged,
  });

  @override
  Widget build(BuildContext context) {
    final headerColor =
        isLowScoreOrFlagged ? context.accentDanger : context.accentSecondary;
    final headerTint = isLowScoreOrFlagged
        ? context.pastelBlushTint
        : context.pastelSageTint;

    return Container(
      height: MediaQuery.of(context).size.height * 0.80,
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: context.textSecondaryColor.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _AiSummaryHeaderRow(
            headerColor: headerColor,
            isLowScoreOrFlagged: isLowScoreOrFlagged,
          ),
          const Divider(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _AiSummaryBanner(
                    snapshotResponse: snapshotResponse,
                    headerColor: headerColor,
                    headerTint: headerTint,
                  ),
                  const SizedBox(height: 16),
                  _AiSummaryProseSection(
                    aiSummary: snapshotResponse.aiSummary,
                    headerColor: headerColor,
                  ),
                  if (snapshotResponse.warnings.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _AiWarningsList(warnings: snapshotResponse.warnings),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiSummaryHeaderRow extends StatelessWidget {
  final Color headerColor;
  final bool isLowScoreOrFlagged;

  const _AiSummaryHeaderRow({
    required this.headerColor,
    required this.isLowScoreOrFlagged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Icon(
            isLowScoreOrFlagged
                ? Icons.warning_amber_rounded
                : Icons.auto_awesome_rounded,
            color: headerColor,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Özet Değerlendirme Raporu',
              style: TextStyle(
                color: context.textPrimaryColor,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.close, color: context.textSecondaryColor),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

class _AiSummaryBanner extends StatelessWidget {
  final ProductAnalysisResponse snapshotResponse;
  final Color headerColor;
  final Color headerTint;

  const _AiSummaryBanner({
    required this.snapshotResponse,
    required this.headerColor,
    required this.headerTint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: headerTint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  snapshotResponse.productName,
                  style: TextStyle(
                    color: context.textPrimaryColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  snapshotResponse.brand,
                  style: TextStyle(
                    color: context.textSecondaryColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${snapshotResponse.organicScore}/100',
              style: TextStyle(
                color: headerColor,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiSummaryProseSection extends StatelessWidget {
  final String aiSummary;
  final Color headerColor;

  const _AiSummaryProseSection({
    required this.aiSummary,
    required this.headerColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'İçerik & Biyokimya Özeti',
          style: TextStyle(
            color: headerColor,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.subtleSurfaceColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            aiSummary.replaceAll(RegExp(r'\.\.\.$'), '.'),
            style: TextStyle(
              color: context.textPrimaryColor,
              fontSize: 13.5,
              height: 1.55,
            ),
          ),
        ),
      ],
    );
  }
}

class _AiWarningsList extends StatelessWidget {
  final List<String> warnings;

  const _AiWarningsList({required this.warnings});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Öne Çıkan Uyarılar',
          style: TextStyle(
            color: context.accentDanger,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        ...warnings.map(
          (w) => Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: context.pastelBlushTint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: context.accentDanger,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    w,
                    style: TextStyle(
                      color: context.textPrimaryColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
