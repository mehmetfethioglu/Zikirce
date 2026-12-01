import 'package:flutter/material.dart';

Future<int?> pickJuzNumberDialog(BuildContext context) {
  return showModalBottomSheet<int>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _JuzPickerSheetBody(sheetContext: ctx),
  );
}

class _JuzPickerSheetBody extends StatelessWidget {
  final BuildContext sheetContext;

  const _JuzPickerSheetBody({required this.sheetContext});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
    return Container(
      height: 380,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B1E24) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Text(
            'Başlamak İstediğiniz Cüzü Seçin',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.1,
              ),
              itemCount: 30,
              itemBuilder: (_, idx) {
                final juz = idx + 1;
                return InkWell(
                  onTap: () => Navigator.of(sheetContext).pop(juz),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF23262F)
                          : const Color(0xFFF4EFE6),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFD4AF37).withValues(alpha: 0.5),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$juz. Cüz',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF1E2B27),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
