import 'package:flutter/material.dart';
import '../../../../core/constants/surah_data_provider.dart';

/// Modal picker allowing the user to select a Surah for a custom Ashr range.
Future<void> showTalimAshrSurahPickerSheet(
  BuildContext context, {
  required int selectedSurahId,
  required Color modeColor,
  required ValueChanged<SureItem> onSelected,
}) {
  return showModalBottomSheet(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).cardColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      String query = '';
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final filtered = SurahDataProvider.surahs.where((s) {
            if (query.isEmpty) return true;
            final q = query.toLowerCase();
            return s.name.toLowerCase().contains(q) ||
                s.id.toString().contains(q) ||
                s.nameArabic.contains(q);
          }).toList();

          return Container(
            height: MediaQuery.of(ctx).size.height * 0.75,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Aşr İçin Sûre Seçin',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Sûre ara (Örn: Haşr, 59)...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (val) => setSheetState(() => query = val),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (ctx, idx) {
                      final s = filtered[idx];
                      return ListTile(
                        selected: s.id == selectedSurahId,
                        selectedTileColor: modeColor.withValues(alpha: 0.1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        leading: CircleAvatar(
                          backgroundColor: modeColor.withValues(alpha: 0.15),
                          child: Text(
                            '${s.id}',
                            style: TextStyle(
                              color: modeColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        title: Text(
                          '${s.name} Sûresi',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text('${s.ayetSayisi} Âyet • ${s.type}'),
                        trailing: Text(
                          s.nameArabic,
                          style: const TextStyle(fontSize: 16),
                        ),
                        onTap: () {
                          onSelected(s);
                          Navigator.of(ctx).pop();
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}
