import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/l10n/tahrir_localizations.dart';
import '../../../../domain/entities/highlight_entity.dart';

/// Bottom sheet allowing readers to pick a highlight category, color, and marginalia note.
class ReaderAddHighlightSheet extends StatefulWidget {
  final String selectedText;
  final Future<void> Function(
    HighlightCategory category,
    String colorHex,
    String note,
  ) onSave;

  const ReaderAddHighlightSheet({
    super.key,
    required this.selectedText,
    required this.onSave,
  });

  @override
  State<ReaderAddHighlightSheet> createState() =>
      _ReaderAddHighlightSheetState();
}

class _ReaderAddHighlightSheetState extends State<ReaderAddHighlightSheet> {
  late final TextEditingController _noteController;
  HighlightCategory _selectedCategory = HighlightCategory.thought;
  String _selectedColorHex = '#F59E0B';

  static const List<(String, String, Color)> _colorOptions = [
    ('#F59E0B', 'Kehribar', Color(0xFFF59E0B)),
    ('#10B981', 'Zümrüt', Color(0xFF10B981)),
    ('#EF4444', 'Lal', Color(0xFFEF4444)),
    ('#3B82F6', 'Safir', Color(0xFF3B82F6)),
    ('#8B5CF6', 'Mor', Color(0xFF8B5CF6)),
  ];

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  String _categoryEmoji(HighlightCategory cat) => switch (cat) {
        HighlightCategory.thought => '💡',
        HighlightCategory.quote => '✨',
        HighlightCategory.question => '❓',
        HighlightCategory.critical => '⚡',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = TahrirLocalizations.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outline.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '✍️ Not & Vurgu Ekle',
                style: GoogleFonts.literata(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  '“${widget.selectedText}”',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.literata(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Kategori Seçin',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: HighlightCategory.values.map((cat) {
                  final isSelected = _selectedCategory == cat;
                  return ChoiceChip(
                    label: Text('${_categoryEmoji(cat)} ${cat.displayName}'),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text(
                'Vurgu Rengi',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: _colorOptions.map((opt) {
                  final (hex, name, color) = opt;
                  final isSelected = _selectedColorHex == hex;
                  return Semantics(
                    button: true,
                    selected: isSelected,
                    label: '$name vurgu rengi',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => setState(() => _selectedColorHex = hex),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(
                            alpha: isSelected ? 0.25 : 0.10,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? color
                                : color.withValues(alpha: 0.4),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              name,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _noteController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Notunuz (İsteğe Bağlı)',
                  hintText:
                      'Bu metin hakkındaki düşüncenizi veya notunuzu yazın...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: Text(l10n.saveNote),
                  onPressed: () async {
                    final note = _noteController.text;
                    Navigator.pop(context);
                    await widget.onSave(
                      _selectedCategory,
                      _selectedColorHex,
                      note,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
