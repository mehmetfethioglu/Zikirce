import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/share_card_data_helper.dart';
import 'spiritual_quote_picker_controls.dart';
import 'spiritual_quote_picker_filters.dart';
import 'spiritual_quote_picker_list.dart';

/// Ayet ve Hadis Seçim Çekmecesi (Arama, Ayet/Hadis Tür Filtresi, Konu Filtresi, Rastgele Seçim ve Özel Giriş)
class SpiritualQuotePickerSheet extends StatefulWidget {
  final SpiritualQuote currentQuote;
  final String initialTopic;
  final List<SpiritualQuote>? extraQuotes;

  const SpiritualQuotePickerSheet({
    super.key,
    required this.currentQuote,
    this.initialTopic = 'all',
    this.extraQuotes,
  });

  static Future<SpiritualQuote?> show({
    required BuildContext context,
    required SpiritualQuote currentQuote,
    String initialTopic = 'all',
    List<SpiritualQuote>? extraQuotes,
  }) {
    return showModalBottomSheet<SpiritualQuote>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SpiritualQuotePickerSheet(
        currentQuote: currentQuote,
        initialTopic: initialTopic,
        extraQuotes: extraQuotes,
      ),
    );
  }

  @override
  State<SpiritualQuotePickerSheet> createState() =>
      _SpiritualQuotePickerSheetState();
}

class _SpiritualQuotePickerSheetState extends State<SpiritualQuotePickerSheet> {
  late String _selectedTopic;
  SpiritualQuoteType? _selectedTypeFilter;
  String _searchQuery = '';
  bool _showCustomInput = false;

  late final TextEditingController _searchController;
  late final TextEditingController _customTextController;
  late final TextEditingController _customSourceController;
  SpiritualQuoteType _customType = SpiritualQuoteType.ayet;

  @override
  void initState() {
    super.initState();
    _selectedTopic = 'all';
    _searchController = TextEditingController();
    _customTextController = TextEditingController();
    _customSourceController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _customTextController.dispose();
    _customSourceController.dispose();
    super.dispose();
  }

  List<SpiritualQuote> _filterQuotes() {
    final allQuotes = <SpiritualQuote>[
      if (widget.extraQuotes != null) ...widget.extraQuotes!,
      ...ShareCardDataHelper.curatedQuotes,
    ];
    final seen = <SpiritualQuote>{};
    final uniqueQuotes = allQuotes.where((q) => seen.add(q)).toList();

    return uniqueQuotes.where((q) {
      if (_selectedTopic != 'all' && q.topic != _selectedTopic) return false;
      if (_selectedTypeFilter != null && q.type != _selectedTypeFilter) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final query = _searchQuery.trim().toLowerCase();
        return q.text.toLowerCase().contains(query) ||
            q.source.toLowerCase().contains(query);
      }
      return true;
    }).toList();
  }

  void _pickRandomFromFiltered(List<SpiritualQuote> filtered) {
    HapticFeedback.mediumImpact();
    final pool =
        filtered.isNotEmpty ? filtered : ShareCardDataHelper.curatedQuotes;
    final picked = ShareCardDataHelper.nextRandomQuote(
      topic: _selectedTopic,
      avoidQuote: widget.currentQuote,
      filterType: _selectedTypeFilter,
      acrossAllTopics: _selectedTopic == 'all',
    );
    Navigator.of(context).pop(pool.contains(picked) ? picked : pool.first);
  }

  void _submitCustomQuote() {
    final text = _customTextController.text.trim();
    if (text.isEmpty) return;
    final src = _customSourceController.text.trim().isNotEmpty
        ? _customSourceController.text.trim()
        : (_customType == SpiritualQuoteType.ayet
            ? 'Kur’ân-ı Kerîm'
            : 'Hadîs-i Şerîf');
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop(
      SpiritualQuote(
        text: text,
        source: src,
        type: _customType,
        topic: widget.initialTopic == 'all' ? 'zikir' : widget.initialTopic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filteredQuotes = _filterQuotes();
    final sheetHeight = MediaQuery.of(context).size.height * 0.82;

    return Container(
      height: sheetHeight,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131920) : const Color(0xFFFDFBF7),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 30,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 44,
            height: 4.5,
            decoration: BoxDecoration(
              color: isDark ? Colors.white24 : Colors.black12,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          QuotePickerSheetHeader(
            isDark: isDark,
            onRandomPick: () => _pickRandomFromFiltered(filteredQuotes),
            onClose: () => Navigator.of(context).pop(),
          ),
          QuotePickerSearchRow(
            isDark: isDark,
            searchController: _searchController,
            searchQuery: _searchQuery,
            showCustomInput: _showCustomInput,
            onQueryChanged: (v) => setState(() => _searchQuery = v),
            onClearQuery: () {
              _searchController.clear();
              setState(() => _searchQuery = '');
            },
            onToggleCustomInput: () =>
                setState(() => _showCustomInput = !_showCustomInput),
          ),
          if (_showCustomInput)
            QuotePickerCustomInputPanel(
              isDark: isDark,
              customType: _customType,
              textController: _customTextController,
              sourceController: _customSourceController,
              onSelectType: (t) => setState(() => _customType = t),
              onSubmit: _submitCustomQuote,
            ),
          const SizedBox(height: 10),
          QuotePickerFilterBar(
            isDark: isDark,
            filteredCount: filteredQuotes.length,
            selectedTypeFilter: _selectedTypeFilter,
            selectedTopic: _selectedTopic,
            onSelectTypeFilter: (t) => setState(() => _selectedTypeFilter = t),
            onSelectTopic: (id) => setState(() => _selectedTopic = id),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: QuotePickerListView(
              isDark: isDark,
              quotes: filteredQuotes,
              currentQuote: widget.currentQuote,
              onSelectQuote: (quote) => Navigator.of(context).pop(quote),
            ),
          ),
        ],
      ),
    );
  }
}
