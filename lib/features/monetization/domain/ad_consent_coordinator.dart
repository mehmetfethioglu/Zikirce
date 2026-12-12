import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Coordinates iOS App Tracking Transparency (ATT) and Google UMP GDPR consent.
class AdConsentCoordinator {
  static final AdConsentCoordinator instance = AdConsentCoordinator._();
  AdConsentCoordinator._();

  static const MethodChannel _platformChannel =
      MethodChannel('com.akarworks.kilerce/notifications');
  static const Duration _channelTimeout = Duration(seconds: 3);
  static const Duration _umpTimeout = Duration(seconds: 5);

  bool _canRequestAds = false;
  bool _consentCompleted = false;

  bool get canRequestAds => _canRequestAds;
  bool get consentCompleted => _consentCompleted;

  /// Requests iOS ATT permission (when applicable) followed by Google UMP consent flow.
  Future<bool> gatherConsentAndCheckCanRequestAds() async {
    if (kIsWeb) {
      _consentCompleted = true;
      _canRequestAds = false;
      return false;
    }

    await _requestIosTrackingIfNeeded();
    final bool allowed = await _runUmpFlow();
    _canRequestAds = allowed;
    _consentCompleted = true;
    return allowed;
  }

  Future<void> _requestIosTrackingIfNeeded() async {
    if (kIsWeb || !Platform.isIOS) return;
    try {
      await _platformChannel
          .invokeMethod<String>('requestTrackingAuthorization')
          .timeout(_channelTimeout);
    } catch (e) {
      debugPrint('AdConsentCoordinator ATT skipped: $e');
    }
  }

  Future<bool> _runUmpFlow() async {
    final Completer<bool> completer = Completer<bool>();
    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          try {
            await ConsentForm.loadAndShowConsentFormIfRequired((formError) {
              if (formError != null) {
                debugPrint('UMP form notice: ${formError.message}');
              }
            }).timeout(_umpTimeout);
            final bool allowed =
                await ConsentInformation.instance.canRequestAds().timeout(_umpTimeout);
            if (!completer.isCompleted) completer.complete(allowed);
          } catch (e) {
            debugPrint('UMP post-update error: $e');
            if (!completer.isCompleted) completer.complete(true);
          }
        },
        (FormError error) {
          debugPrint('UMP consent info update skipped: ${error.message}');
          if (!completer.isCompleted) completer.complete(true);
        },
      );
    } catch (e) {
      debugPrint('UMP requestConsentInfoUpdate fallback: $e');
      if (!completer.isCompleted) completer.complete(true);
    }

    return completer.future.timeout(
      _umpTimeout,
      onTimeout: () => true,
    );
  }

  Future<bool> isPrivacyOptionsRequired() async {
    if (kIsWeb) return false;
    try {
      final status = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus()
          .timeout(_umpTimeout);
      return status == PrivacyOptionsRequirementStatus.required;
    } catch (e) {
      debugPrint('UMP privacy options status fallback: $e');
      return false;
    }
  }

  Future<void> showPrivacyOptionsForm() async {
    if (kIsWeb) return;
    try {
      await ConsentForm.showPrivacyOptionsForm((formError) {
        if (formError != null) {
          debugPrint('UMP privacy options notice: ${formError.message}');
        }
      }).timeout(_umpTimeout);
      _canRequestAds = await ConsentInformation.instance
          .canRequestAds()
          .timeout(_umpTimeout, onTimeout: () => _canRequestAds);
    } catch (e) {
      debugPrint('UMP showPrivacyOptionsForm error: $e');
    }
  }
}
