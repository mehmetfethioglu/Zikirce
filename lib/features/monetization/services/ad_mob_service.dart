import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdMobService {
  static final AdMobService instance = AdMobService._internal();

  AdMobService._internal();

  // Test Rewarded Ad Unit ID (Google Official Test ID)
  static String get rewardedAdUnitId {
    return defaultTargetPlatform == TargetPlatform.android
        ? 'ca-app-pub-3940256099942544/5224354917' // Android Test Rewarded ID
        : 'ca-app-pub-3940256099942544/1712485313'; // iOS Test Rewarded ID
  }

  Future<void> initAdMob() async {
    await MobileAds.instance.initialize();
    debugPrint('Google Mobile Ads initialized with Test Unit IDs.');
  }

  void showSimulatedRewardedAd({required VoidCallback onRewardGranted}) {
    // Simulated test rewarded ad flow for development & testing
    debugPrint('Simulated Rewarded Ad playing...');
    onRewardGranted();
  }
}
