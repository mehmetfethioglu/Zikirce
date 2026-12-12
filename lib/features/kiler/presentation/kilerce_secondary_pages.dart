import 'package:flutter/material.dart';
import '../../scanner/presentation/scanner_screen.dart';
import 'kiler_pantry_screen.dart';
import 'kilerce_hub_controller.dart';

/// Standalone secondary route for Kilerim opened from the Alisveris hub card.
class KilerPantryPage extends StatelessWidget {
  const KilerPantryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Kilerim'),
      ),
      body: KilerPantryScreen(
        onOpenRecipesTab: () {
          Navigator.of(context).pop();
          KilerceHubController.switchToTab(1);
        },
        onOpenScannerTab: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const BarcodeScannerPage(),
            ),
          );
        },
        onOpenShoppingTab: () {
          Navigator.of(context).pop();
          KilerceHubController.switchToTab(2);
        },
      ),
    );
  }
}

/// Standalone secondary route for Barkod & Analiz opened from the Alisveris hub card.
class BarcodeScannerPage extends StatelessWidget {
  const BarcodeScannerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Barkod & Analiz'),
      ),
      body: ScannerScreen(
        embeddedInHub: false,
        onOpenArenaTab: () {
          Navigator.of(context).pop();
          KilerceHubController.switchToTab(1);
        },
      ),
    );
  }
}
