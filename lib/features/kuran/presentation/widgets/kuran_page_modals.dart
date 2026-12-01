import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';

void showKuranBadgeDetailModal({
  required BuildContext context,
  required String title,
  required String icon,
  required String description,
  required String category,
}) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _BadgeDetailModalBody(
      sheetContext: ctx,
      title: title,
      icon: icon,
      description: description,
      category: category,
    ),
  );
}

class _BadgeDetailModalBody extends StatelessWidget {
  final BuildContext sheetContext;
  final String title;
  final String icon;
  final String description;
  final String category;

  const _BadgeDetailModalBody({
    required this.sheetContext,
    required this.title,
    required this.icon,
    required this.description,
    required this.category,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E2128) : Colors.white;
    final primaryTextColor =
        isDark ? const Color(0xFFE8DDD0) : const Color(0xFF1E2B27);
    final secondaryTextColor =
        isDark ? const Color(0xFFA89888) : const Color(0xFF506861);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF2D7D76).withValues(alpha: 0.15),
                border: Border.all(color: const Color(0xFF2D7D76), width: 2),
              ),
              alignment: Alignment.center,
              child: Text(icon, style: const TextStyle(fontSize: 30)),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: primaryTextColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              category,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2D7D76),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.4,
                color: secondaryTextColor,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2D7D76),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text(
                  'Tamam',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CreateHatimDialog extends StatefulWidget {
  final String initialTitle;
  final VoidCallback onOpenHatimDuasi;
  final ValueChanged<String> onCreateHatim;

  const CreateHatimDialog({
    super.key,
    required this.initialTitle,
    required this.onOpenHatimDuasi,
    required this.onCreateHatim,
  });

  @override
  State<CreateHatimDialog> createState() => _CreateHatimDialogState();
}

class _CreateHatimDialogState extends State<CreateHatimDialog> {
  late final TextEditingController _titleController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          const Text('🕌 ', style: TextStyle(fontSize: 22)),
          Text(
            l10n.translate('Quran_NewHatimDialogTitle'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleController,
            decoration: InputDecoration(
              labelText: l10n.translate('Quran_HatimTitleLabel'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              filled: true,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFB57D15),
                side: BorderSide(
                  color: const Color(0xFFD4AF37).withValues(alpha: 0.65),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onPressed: () {
                Navigator.of(context).pop();
                widget.onOpenHatimDuasi();
              },
              icon: const Text('🤲', style: TextStyle(fontSize: 15)),
              label: const Text(
                'Sadece Hatim Duası Oku (Harici Hatim)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2D7D76),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () {
            final title = _titleController.text.trim();
            if (title.isNotEmpty) {
              Navigator.of(context).pop();
              widget.onCreateHatim(title);
            }
          },
          child: Text(l10n.quranPageStart),
        ),
      ],
    );
  }
}
