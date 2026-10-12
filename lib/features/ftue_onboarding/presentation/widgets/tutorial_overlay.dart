import 'package:flutter/material.dart';
import 'package:lugat/core/constants/app_colors.dart';

class TutorialStep {
  final String title;
  final String description;
  final String iconEmoji;

  TutorialStep({
    required this.title,
    required this.description,
    required this.iconEmoji,
  });
}

class TutorialOverlay extends StatefulWidget {
  final VoidCallback onTutorialCompleted;

  const TutorialOverlay({
    super.key,
    required this.onTutorialCompleted,
  });

  @override
  State<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends State<TutorialOverlay> {
  int _currentStepIndex = 0;

  final List<TutorialStep> _steps = [
    TutorialStep(
      title: "Kadim Kütüphaneye Adım At 🏛️",
      description:
          "Zamanla harabeye dönmüş kütüphaneye hoş geldin! Bilgiyi çözdükçe kütüphane eski ihtişamına kavuşacak.",
      iconEmoji: "🏛️",
    ),
    TutorialStep(
      title: "İlk Kelimeyi Türet 🔤",
      description:
          "Dairesel kelime çarkından harfleri parmağınla birleştir. Bulduğun her kelime bilgi ağacının düğümlerini açar.",
      iconEmoji: "🔤",
    ),
    TutorialStep(
      title: "Sokrates ile Sohbet Et 🏛️",
      description:
          "Açılan her bilgi tarihi bir maskot getirir. Sokrates kütüphanede dolaşmaya başladı! Ona dokun ve özlü sözlerini dinle.",
      iconEmoji: "📜",
    ),
    TutorialStep(
      title: "Kütüphaneni Yenile 🛠️",
      description:
          "Kazanılan altınlarla kırık masaları ve rafları 3 farklı dekorasyon stiliyle yenile!",
      iconEmoji: "🛠️",
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final step = _steps[_currentStepIndex];

    return Container(
      color: Colors.black.withValues(alpha: 0.8),
      padding: const EdgeInsets.all(32.0),
      child: Center(
        child: Card(
          color: AppColors.cardDark,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
              side: const BorderSide(color: AppColors.primaryGold, width: 2)),
          child: Padding(
            padding: const EdgeInsets.all(28.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Adım ${_currentStepIndex + 1} / ${_steps.length}",
                      style: const TextStyle(
                          color: AppColors.primaryGold,
                          fontWeight: FontWeight.bold),
                    ),
                    TextButton(
                      onPressed: widget.onTutorialCompleted,
                      child: const Text(
                        "Öğreticiyi Atla ⏩",
                        style: TextStyle(
                          color: Colors.white60,
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(step.iconEmoji, style: const TextStyle(fontSize: 54)),
                const SizedBox(height: 16),
                Text(
                  step.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  step.description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 14, color: Colors.white70, height: 1.5),
                ),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGold,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        if (_currentStepIndex + 1 < _steps.length) {
                          setState(() {
                            _currentStepIndex++;
                          });
                        } else {
                          widget.onTutorialCompleted();
                        }
                      },
                      child: Text(
                        _currentStepIndex + 1 < _steps.length
                            ? "Devam Et ->"
                            : "Kütüphaneyi Başlat! 🎉",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
