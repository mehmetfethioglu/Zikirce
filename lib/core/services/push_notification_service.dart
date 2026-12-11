import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

import '../../data/services/cloud_sync_service.dart';
import '../config/cloud_config.dart';

/// Real-time Top-3 overtake & rank push notification service (FCM).
abstract interface class PushNotificationService {
  Future<void> initAndSync({required bool rankAlertsEnabled});
  Future<void> syncRankAlertsPreference(bool enabled);
  void dispose();
}

class NoopPushNotificationService implements PushNotificationService {
  const NoopPushNotificationService();

  @override
  Future<void> initAndSync({required bool rankAlertsEnabled}) async {}

  @override
  Future<void> syncRankAlertsPreference(bool enabled) async {}

  @override
  void dispose() {}
}

class FcmPushNotificationService implements PushNotificationService {
  FcmPushNotificationService({
    required http.Client httpClient,
    required CloudSyncService cloudSyncService,
    CloudConfig cloudConfig = CloudConfig.production,
    FlutterLocalNotificationsPlugin? localNotifications,
  })  : _client = httpClient,
        _cloudSync = cloudSyncService,
        _config = cloudConfig,
        _localNotifications =
            localNotifications ?? FlutterLocalNotificationsPlugin();

  static const String _channelId = 'cuhela_rank_alerts';
  static const String _channelName = 'Sıralama Bildirimleri';
  static const String _channelDesc =
      'İlk 3 sıralamada geçildiğinde anlık oyun uyarıları';

  final http.Client _client;
  final CloudSyncService _cloudSync;
  final CloudConfig _config;
  final FlutterLocalNotificationsPlugin _localNotifications;

  bool _firebaseReady = false;
  bool _channelReady = false;
  bool _rankAlertsEnabled = true;
  String? _lastSentToken;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundMsgSub;

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> _ensureChannel() async {
    if (_channelReady || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    try {
      final android = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.high,
        ),
      );
      _channelReady = true;
    } catch (error) {
      debugPrint('Push channel setup skipped: $error');
    }
  }

  @override
  Future<void> initAndSync({required bool rankAlertsEnabled}) async {
    _rankAlertsEnabled = rankAlertsEnabled;
    if (!_isMobilePlatform || !_cloudSync.isEnabled) return;

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseReady = true;
    } catch (error) {
      _firebaseReady = false;
      debugPrint('Firebase push init skipped (config missing or disabled): $error');
      return;
    }

    await _ensureChannel();
    final messaging = FirebaseMessaging.instance;

    try {
      if (rankAlertsEnabled) {
        await messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
      }

      _tokenRefreshSub ??= messaging.onRegistered.listen((nextToken) {
        if (nextToken.isNotEmpty) {
          unawaited(_registerToken(nextToken, _rankAlertsEnabled));
        }
      });

      await messaging.register();

      _foregroundMsgSub ??= FirebaseMessaging.onMessage.listen((message) {
        if (!_rankAlertsEnabled) return;
        unawaited(_showForegroundBanner(message));
      });
    } catch (error) {
      debugPrint('FCM registration skipped: $error');
    }
  }

  Future<void> _showForegroundBanner(RemoteMessage message) async {
    final title = message.notification?.title;
    final body = message.notification?.body;
    if (title == null || body == null) return;
    try {
      await _localNotifications.show(
        message.hashCode & 0x7FFFFFFF,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDesc,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    } catch (error) {
      debugPrint('Foreground push banner skipped: $error');
    }
  }

  Uri _endpointUri(String path) {
    final base = _config.apiBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    return Uri.parse('$base$path');
  }

  Future<void> _registerToken(String token, bool rankAlertsEnabled) async {
    try {
      final resp = await _client
          .post(
            _endpointUri('/v1/push/register'),
            headers: {
              ..._cloudSync.buildAuthHeaders(),
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'fcmToken': token,
              'platform':
                  defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
              'rankAlertsEnabled': rankAlertsEnabled,
              'tzOffsetMin': DateTime.now().timeZoneOffset.inMinutes,
            }),
          )
          .timeout(_config.requestTimeout);
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        _lastSentToken = token;
      }
    } catch (error) {
      debugPrint('Push token upload skipped: $error');
    }
  }

  @override
  Future<void> syncRankAlertsPreference(bool enabled) async {
    _rankAlertsEnabled = enabled;
    if (!_isMobilePlatform || !_cloudSync.isEnabled) return;
    if (enabled && _lastSentToken == null) {
      await initAndSync(rankAlertsEnabled: true);
    }
    if (!_firebaseReady && _lastSentToken == null) return;

    try {
      await _client
          .put(
            _endpointUri('/v1/push/preferences'),
            headers: {
              ..._cloudSync.buildAuthHeaders(),
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'rankAlertsEnabled': enabled,
              'tzOffsetMin': DateTime.now().timeZoneOffset.inMinutes,
            }),
          )
          .timeout(_config.requestTimeout);
    } catch (error) {
      debugPrint('Push preference sync skipped: $error');
    }
  }

  @override
  void dispose() {
    unawaited(_tokenRefreshSub?.cancel());
    unawaited(_foregroundMsgSub?.cancel());
    _tokenRefreshSub = null;
    _foregroundMsgSub = null;
  }
}
