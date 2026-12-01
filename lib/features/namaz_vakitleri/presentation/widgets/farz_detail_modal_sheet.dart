import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/models/farz_knowledge_item.dart';
import 'farz_detail_modal_sections.dart';

class FarzDetailModalSheet extends StatefulWidget {
  final FarzKnowledgeItem item;
  final String? prayerName;
  final bool isRead;
  final VoidCallback onToggleRead;
  final VoidCallback? onStartQuiz;

  const FarzDetailModalSheet({
    super.key,
    required this.item,
    this.prayerName,
    required this.isRead,
    required this.onToggleRead,
    this.onStartQuiz,
  });

  @override
  State<FarzDetailModalSheet> createState() => _FarzDetailModalSheetState();
}

class _FarzDetailModalSheetState extends State<FarzDetailModalSheet> {
  late bool _currentRead;

  @override
  void initState() {
    super.initState();
    _currentRead = widget.isRead;
  }

  void _copyToClipboard(BuildContext context) {
    final text = '32 Farz - Farz #${widget.item.id}: ${widget.item.title}\n\n'
        '${widget.item.notificationSummary}\n\n'
        '${widget.item.fullContent}\n\n'
        'Kaynak: ${widget.item.sourceCitation}';
    Clipboard.setData(ClipboardData(text: text));
    HapticService.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Farz bilgisi panoya kopyalandı 📋'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 40,
                height: 4.5,
                decoration: BoxDecoration(
                  color: colors.secondaryTextAlt.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              FarzDetailHeader(
                colors: colors,
                item: widget.item,
                prayerName: widget.prayerName,
                onShare: () => _copyToClipboard(context),
                onClose: () => Navigator.of(context).pop(),
              ),
              const Divider(height: 1),
              Expanded(
                child: _FarzDetailBody(
                  colors: colors,
                  item: widget.item,
                  prayerName: widget.prayerName,
                  scrollController: scrollController,
                ),
              ),
              FarzDetailBottomBar(
                colors: colors,
                isRead: _currentRead,
                onToggleRead: () {
                  setState(() => _currentRead = !_currentRead);
                  widget.onToggleRead();
                },
                onStartQuiz: widget.onStartQuiz == null
                    ? null
                    : () {
                        if (!_currentRead) {
                          setState(() => _currentRead = true);
                          widget.onToggleRead();
                        }
                        Navigator.of(context).pop();
                        widget.onStartQuiz!();
                      },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FarzDetailBody extends StatelessWidget {
  final AppThemeColors colors;
  final FarzKnowledgeItem item;
  final String? prayerName;
  final ScrollController scrollController;

  const _FarzDetailBody({
    required this.colors,
    required this.item,
    required this.prayerName,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: scrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Text(
          item.title,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
        if (item.term.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            item.term,
            style: TextStyle(
              fontSize: 14,
              fontStyle: FontStyle.italic,
              color: colors.accent,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        const SizedBox(height: 14),
        _FarzNotificationSummaryBox(
          colors: colors,
          prayerName: prayerName,
          summary: item.notificationSummary,
        ),
        const SizedBox(height: 16),
        if (item.keyPoints.isNotEmpty) ...[
          _FarzKeyPointsSection(colors: colors, keyPoints: item.keyPoints),
          const SizedBox(height: 16),
        ],
        Text(
          'Diyanet İlmihali Açıklaması',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          item.fullContent,
          style: TextStyle(
            fontSize: 14,
            height: 1.6,
            letterSpacing: 0.2,
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.pageBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.borderStroke),
          ),
          child: Row(
            children: [
              Icon(Icons.verified_outlined, color: colors.accent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Kaynak: ${item.sourceCitation}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: colors.secondaryTextAlt,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FarzNotificationSummaryBox extends StatelessWidget {
  final AppThemeColors colors;
  final String? prayerName;
  final String summary;

  const _FarzNotificationSummaryBox({
    required this.colors,
    required this.prayerName,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    final label = (prayerName != null && prayerName!.trim().isNotEmpty)
        ? '${prayerName!.trim()} Vakti Bildirimi Özeti'
        : 'Ezan Bildirimi Özeti';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.accent.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.notifications_active_outlined,
            color: colors.accent,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: colors.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  summary,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: colors.primaryText,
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

class _FarzKeyPointsSection extends StatelessWidget {
  final AppThemeColors colors;
  final List<String> keyPoints;

  const _FarzKeyPointsSection({
    required this.colors,
    required this.keyPoints,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Öne Çıkan Esaslar',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: 8),
        ...keyPoints.map(
          (point) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: colors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    point,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: colors.primaryText,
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
