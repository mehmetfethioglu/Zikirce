import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/share_card_data_helper.dart';

class QuotePickerSheetHeader extends StatelessWidget {
  final bool isDark;
  final VoidCallback onRandomPick;
  final VoidCallback onClose;

  const QuotePickerSheetHeader({
    super.key,
    required this.isDark,
    required this.onRandomPick,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(
                Icons.menu_book_rounded,
                color: AppColors.gold500,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'Ayet & Hadis Seç',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
          Row(
            children: [
              TextButton.icon(
                onPressed: onRandomPick,
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.gold500.withValues(alpha: 0.16),
                  foregroundColor:
                      isDark ? AppColors.gold400 : const Color(0xFF92400E),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.casino_rounded, size: 16),
                label: const Text(
                  'Rastgele Seç',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded),
                color: isDark ? Colors.white54 : Colors.black54,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class QuotePickerSearchRow extends StatelessWidget {
  final bool isDark;
  final TextEditingController searchController;
  final String searchQuery;
  final bool showCustomInput;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClearQuery;
  final VoidCallback onToggleCustomInput;

  const QuotePickerSearchRow({
    super.key,
    required this.isDark,
    required this.searchController,
    required this.searchQuery,
    required this.showCustomInput,
    required this.onQueryChanged,
    required this.onClearQuery,
    required this.onToggleCustomInput,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: searchController,
              onChanged: onQueryChanged,
              style: TextStyle(
                fontSize: 13.5,
                color: isDark ? Colors.white : Colors.black87,
              ),
              decoration: InputDecoration(
                hintText: 'Ayet, hadis, sûre veya konu ara...',
                hintStyle: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.white38 : Colors.black38,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 19,
                  color: isDark ? Colors.white54 : Colors.black45,
                ),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: onClearQuery,
                      )
                    : null,
                filled: true,
                fillColor: isDark
                    ? const Color(0xFF1A232E)
                    : const Color(0xFFF2ECE1),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onToggleCustomInput();
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                color: showCustomInput
                    ? AppColors.gold500
                    : (isDark
                        ? const Color(0xFF1A232E)
                        : const Color(0xFFF2ECE1)),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.gold500.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.edit_note_rounded,
                    size: 18,
                    color: showCustomInput ? Colors.black : AppColors.gold500,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Özel Yaz',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: showCustomInput
                          ? Colors.black
                          : (isDark ? Colors.white : Colors.black87),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class QuotePickerCustomInputPanel extends StatelessWidget {
  final bool isDark;
  final SpiritualQuoteType customType;
  final TextEditingController textController;
  final TextEditingController sourceController;
  final ValueChanged<SpiritualQuoteType> onSelectType;
  final VoidCallback onSubmit;

  const QuotePickerCustomInputPanel({
    super.key,
    required this.isDark,
    required this.customType,
    required this.textController,
    required this.sourceController,
    required this.onSelectType,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final fieldFill = isDark ? const Color(0xFF131920) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 10, 20, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A232E) : const Color(0xFFF5EFE2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold500.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ChoiceChip(
                label: const Text(
                  '📖 Âyet-i Kerîme',
                  style: TextStyle(fontSize: 11.5),
                ),
                selected: customType == SpiritualQuoteType.ayet,
                onSelected: (_) => onSelectType(SpiritualQuoteType.ayet),
                visualDensity: VisualDensity.compact,
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text(
                  '📜 Hadîs / Hikmetli Söz',
                  style: TextStyle(fontSize: 11.5),
                ),
                selected: customType == SpiritualQuoteType.hadis,
                onSelected: (_) => onSelectType(SpiritualQuoteType.hadis),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: textController,
            maxLines: 2,
            style: TextStyle(fontSize: 13, color: textColor),
            decoration: InputDecoration(
              hintText: 'Paylaşım kartında görünecek metni yazın...',
              filled: true,
              fillColor: fieldFill,
              contentPadding: const EdgeInsets.all(10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: sourceController,
                  style: TextStyle(fontSize: 12.5, color: textColor),
                  decoration: InputDecoration(
                    hintText: 'Kaynak (Örn: Bakara Sûresi, 286)',
                    filled: true,
                    fillColor: fieldFill,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: onSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.gold500,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Karta Uygula',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
