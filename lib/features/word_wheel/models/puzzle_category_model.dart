import 'package:flutter/material.dart';

class PuzzleCategory {
  final String id;
  final String title;
  final String icon;
  final String description;
  final List<String> gradientColors;
  final String mascot;
  final int sortOrder;
  final bool isActive;

  const PuzzleCategory({
    required this.id,
    required this.title,
    required this.icon,
    required this.description,
    required this.gradientColors,
    required this.mascot,
    this.sortOrder = 0,
    this.isActive = true,
  });

  List<Color> get colors => gradientColors
      .map((hex) => Color(int.parse(hex.replaceAll('#', '0xff'))))
      .toList();

  factory PuzzleCategory.fromJson(Map<String, dynamic> json) {
    List<String> gradients = ['#10B981', '#059669'];
    if (json['gradient_colors'] != null && json['gradient_colors'] is List) {
      gradients = (json['gradient_colors'] as List).map((e) => e.toString()).toList();
    } else if (json['gradient_start'] != null && json['gradient_end'] != null) {
      gradients = [json['gradient_start'].toString(), json['gradient_end'].toString()];
    } else if (json['gradient'] != null && json['gradient'] is List) {
      gradients = (json['gradient'] as List).map((e) => e.toString()).toList();
    }

    return PuzzleCategory(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Kategori',
      icon: json['icon']?.toString() ?? '📜',
      description: json['description']?.toString() ?? (json['desc']?.toString() ?? ''),
      gradientColors: gradients,
      mascot: json['mascot']?.toString() ?? 'Sokrates',
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'icon': icon,
        'description': description,
        'gradient_start': gradientColors.isNotEmpty ? gradientColors.first : '#10B981',
        'gradient_end': gradientColors.length > 1 ? gradientColors[1] : '#059669',
        'mascot': mascot,
        'sort_order': sortOrder,
        'is_active': isActive,
      };

  static List<PuzzleCategory> get defaultCategories => const [
        PuzzleCategory(
          id: 'turk_atasozleri',
          title: 'Türk Atasözleri',
          icon: '📜',
          description: 'Kadim Türk kültürünün asırlık bilgelik ve öğüt dolu atasözleri.',
          gradientColors: ['#10B981', '#059669'],
          mascot: 'Sokrates',
          sortOrder: 1,
        ),
        PuzzleCategory(
          id: 'tarih_felsefe',
          title: 'Tarih & Felsefe',
          icon: '🏛️',
          description: 'Dünya tarihini ve felsefi düşünce ekollerini şekillendiren efsanevi sözler.',
          gradientColors: ['#F59E0B', '#D97706'],
          mascot: 'İbn-i Sina',
          sortOrder: 2,
        ),
        PuzzleCategory(
          id: 'saglik_tip',
          title: 'Sağlık & Tıp',
          icon: '🌿',
          description: 'İbn-i Sina ve kadim şifahanelerin şifalı tıp öğretileri.',
          gradientColors: ['#06B6D4', '#0891B2'],
          mascot: 'İbn-i Sina',
          sortOrder: 3,
        ),
        PuzzleCategory(
          id: 'uzay_fizik',
          title: 'Uzay & Fizik',
          icon: '🔭',
          description: 'Evrenin sırları, astronomi rasathaneleri ve kuantum teorileri.',
          gradientColors: ['#8B5CF6', '#6D28D9'],
          mascot: 'Albert Einstein',
          sortOrder: 4,
        ),
        PuzzleCategory(
          id: 'bilgelik_hikmet',
          title: 'Bilgelik & Hikmet',
          icon: '🦉',
          description: 'Zihin açan derin vecizeler ve zamansız hayat tecrübeleri.',
          gradientColors: ['#EC4899', '#BE185D'],
          mascot: 'Sokrates',
          sortOrder: 5,
        ),
      ];
}
