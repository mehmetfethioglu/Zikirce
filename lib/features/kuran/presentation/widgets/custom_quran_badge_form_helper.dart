import 'package:flutter/material.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Özel Kur'an rozeti formu için seçenek sabitleri, etiketler ve sayı giriş diyaloğu.
abstract final class CustomQuranBadgeFormHelper {
  static const List<String> scopes = [
    'Sure Okuma',
    'Cüz Okuma',
    'Sayfa Okuma',
    'Hatim Takibi',
  ];

  static const List<String> pageOptions = [
    '1 Sayfa/Gün',
    '3 Sayfa/Gün',
    '5 Sayfa/Gün',
    '10 Sayfa/Gün',
    '20 Sayfa/Gün',
  ];

  static const List<int> targetDaysPresets = [
    0, 7, 14, 21, 33, 40, 70, 99, 100, 313, 500, 1000, -1,
  ];

  static const List<int> dailyTargetPresets = [
    1, 2, 3, 5, 7, 10, 21, 33, 40, 0, -1,
  ];

  static const List<String> emojis = ['📖', '✨', '🕌', '🌟', '📜', '🕊️'];

  static List<int> mergePresetOption(List<int> presets, int selected) {
    if (presets.contains(selected)) return presets;
    final list = List<int>.from(presets);
    list.insert(list.length - 1, selected);
    return list;
  }

  static String targetDayLabel(int days) {
    switch (days) {
      case 0:
        return 'Sonsuz (∞ - Sürekli Vird)';
      case 7:
      case 14:
      case 21:
        return '$days Okuma / Gün';
      case 33:
        return '33 Okuma (Tesbihat)';
      case 40:
        return '40 Okuma (Muhafız Sırrı)';
      case 70:
        return '70 Okuma (İstiğfar Eşiği)';
      case 99:
        return '99 Okuma (Esma Mertebesi)';
      case 100:
        return '100 Okuma (Dost Menzili)';
      case 313:
        return '313 Okuma (Bedir Ashabı)';
      case 500:
        return '500 Okuma';
      case 1000:
        return '1000 Okuma (Büyük Vird)';
      case -1:
        return '✏️ Özel Hedef Sayısı Gir...';
      default:
        return '$days Okuma Hedefi';
    }
  }

  static String dailyTargetLabel(int count) {
    switch (count) {
      case 0:
        return 'Serbest (Hedefsiz Okuma)';
      case 1:
        return 'Günde 1 Kez (Standart)';
      case 3:
        return 'Günde 3 Kez (Sünnet)';
      case 5:
        return 'Günde 5 Kez (Vakit Başı)';
      case -1:
        return '✏️ Özel Günlük Sayı Gir...';
      default:
        return 'Günde $count Kez';
    }
  }

  static ({String scope, String scopeValue, String scopeDisplayName})
      resolveScopeSelection({
    required String selectedScope,
    required int selectedSurahIndex,
    required int selectedJuzIndex,
    required String selectedPageOption,
  }) {
    if (selectedScope == 'Sure Okuma') {
      if (selectedSurahIndex < 0 ||
          selectedSurahIndex >= SurahDataProvider.surahs.length) {
        return (
          scope: 'Surah',
          scopeValue: 'All',
          scopeDisplayName: 'Tüm Sureler',
        );
      }
      final surah = SurahDataProvider.surahs[selectedSurahIndex];
      return (
        scope: 'Surah',
        scopeValue: surah.id.toString(),
        scopeDisplayName: '${surah.id}. ${surah.name}',
      );
    }
    if (selectedScope == 'Cüz Okuma') {
      final juzNum = selectedJuzIndex + 1;
      return (
        scope: 'Juz',
        scopeValue: juzNum.toString(),
        scopeDisplayName: '$juzNum. Cüz',
      );
    }
    if (selectedScope == 'Sayfa Okuma') {
      return (
        scope: 'Page',
        scopeValue: selectedPageOption,
        scopeDisplayName: selectedPageOption,
      );
    }
    return (
      scope: 'Hatim',
      scopeValue: 'Hatim',
      scopeDisplayName: 'Hatim Okuma',
    );
  }

  static Future<void> showCustomNumberInputDialog({
    required BuildContext context,
    required String title,
    required String hintText,
    required int initialValue,
    required ValueChanged<int> onConfirm,
  }) async {
    final controller = TextEditingController(
      text: initialValue > 0 ? initialValue.toString() : '',
    );
    final colors = context.colors;

    try {
      final result = await showDialog<int>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: colors.cardBackground,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
            ),
          ),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            style: TextStyle(fontSize: 16, color: colors.primaryText),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(color: colors.secondaryTextAlt),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('İptal', style: TextStyle(color: colors.secondaryTextAlt)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF5252),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                final val = int.tryParse(controller.text.trim());
                if (val != null && val >= 0) Navigator.of(ctx).pop(val);
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      );
      if (result != null) onConfirm(result);
    } finally {
      controller.dispose();
    }
  }
}
