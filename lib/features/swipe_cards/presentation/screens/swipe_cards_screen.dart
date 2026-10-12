import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/core/services/local_data_service.dart';

class KnowledgeCardItem {
  final String id;
  final String title;
  final String category;
  final String mascotName;
  final String fact;
  final List<String> bgGradient;

  KnowledgeCardItem({
    required this.id,
    required this.title,
    required this.category,
    required this.mascotName,
    required this.fact,
    required this.bgGradient,
  });

  factory KnowledgeCardItem.fromJson(Map<String, dynamic> json) {
    return KnowledgeCardItem(
      id: json['id'],
      title: json['title'],
      category: json['category'],
      mascotName: json['mascot_name'],
      fact: json['fact'],
      bgGradient: List<String>.from(json['bg_gradient']),
    );
  }
}

class SwipeCardsScreen extends StatefulWidget {
  const SwipeCardsScreen({super.key});

  @override
  State<SwipeCardsScreen> createState() => _SwipeCardsScreenState();
}

class _SwipeCardsScreenState extends State<SwipeCardsScreen> {
  final CardSwiperController _swiperController = CardSwiperController();
  final GlobalKey _globalKey = GlobalKey();
  List<KnowledgeCardItem> _cards = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCards();
  }

  Future<void> _loadCards() async {
    final raw = await LocalDataService.loadKnowledgeCards();
    setState(() {
      _cards = raw.map((json) => KnowledgeCardItem.fromJson(json)).toList();
      _isLoading = false;
    });
  }

  Future<void> _shareCardSnapshot() async {
    try {
      final boundary =
          _globalKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final pngBytes = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final file = await File('${tempDir.path}/lugat_card_share.png').create();
      await file.writeAsBytes(pngBytes);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: '🏛️ Lügat: Kadim Kütüphane ile günün bilgisini keşfettim!',
      );
    } catch (e) {
      debugPrint('Share error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return const Scaffold(
        body: Center(
            child: CircularProgressIndicator(color: AppColors.emeraldGreen)),
      );
    }

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: const Text("Günlük Bilgi Kartları 🎴",
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark ? AppColors.darkGradient : AppColors.lightGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: CardSwiper(
                    controller: _swiperController,
                    cardsCount: _cards.length,
                    cardBuilder: (context, index, percentX, percentY) {
                      final item = _cards[index];
                      final colors = item.bgGradient
                          .map((c) => Color(
                              int.parse(c.replaceAll('#', '0xff'))))
                          .toList();

                      return RepaintBoundary(
                        key: index == 0 ? _globalKey : null,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            gradient: LinearGradient(
                              colors: colors,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 16,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(28.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Chip(
                                    backgroundColor:
                                        Colors.black.withValues(alpha: 0.3),
                                    label: Text(
                                      item.category,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12),
                                    ),
                                  ),
                                  const Text(
                                    "🏛️ LÜGAT",
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Text(
                                item.title,
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                item.fact,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white.withValues(alpha: 0.9),
                                  height: 1.6,
                                ),
                              ),
                              const Spacer(),
                              Row(
                                children: [
                                  const CircleAvatar(
                                    backgroundColor: Colors.white,
                                    child: Icon(Icons.person,
                                        color: Colors.black),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    "Anlatan: ${item.mascotName}",
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emeraldGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () => _shareCardSnapshot(),
                    icon: const Icon(Icons.share),
                    label: const Text("Hikayede Paylaş 🚀",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
