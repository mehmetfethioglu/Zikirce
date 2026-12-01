import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:zikirce/core/services/ios_alarmkit_service.dart';
import 'package:zikirce/core/services/local_notification_channels.dart';
import 'package:zikirce/core/services/local_notification_special_weekly.dart';
import 'package:zikirce/core/services/prayer_times_service.dart';

({int sampleRate, int channels, int bitsPerSample, double durationSeconds})
    _readWavMetadata(String path) {
  final bytes = File(path).readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  final channels = data.getUint16(22, Endian.little);
  final sampleRate = data.getUint32(24, Endian.little);
  final bitsPerSample = data.getUint16(34, Endian.little);

  // Locate 'data' subchunk safely
  var offset = 12;
  var dataChunkSize = 0;
  while (offset + 8 <= bytes.length) {
    final chunkId = String.fromCharCodes(bytes.sublist(offset, offset + 4));
    final chunkSize = data.getUint32(offset + 4, Endian.little);
    if (chunkId == 'data') {
      dataChunkSize = chunkSize;
      break;
    }
    offset += 8 + chunkSize;
  }
  final bytesPerSecond = sampleRate * channels * (bitsPerSample ~/ 8);
  final durationSeconds = bytesPerSecond > 0 ? dataChunkSize / bytesPerSecond : 0.0;
  return (
    sampleRate: sampleRate,
    channels: channels,
    bitsPerSample: bitsPerSample,
    durationSeconds: durationSeconds,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.akarworks.zikirce/ios_alarmkit');

  setUpAll(() {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    IosAlarmKitService.resetForTesting();
  });

  group('iOS audio phrase-pause clips compliance', () {
    test('ezan.wav, sela.wav, and feraciye.wav are 16kHz mono 16-bit PCM under 30s', () {
      final expectedDurations = <String, ({double min, double max})>{
        'ios/Runner/ezan.wav': (min: 13.5, max: 14.5),
        'ios/Runner/sela.wav': (min: 16.5, max: 17.5),
        'ios/Runner/feraciye.wav': (min: 23.8, max: 24.8),
      };

      for (final entry in expectedDurations.entries) {
        expect(File(entry.key).existsSync(), isTrue, reason: entry.key);
        final meta = _readWavMetadata(entry.key);
        expect(meta.sampleRate, 16000, reason: entry.key);
        expect(meta.channels, 1, reason: entry.key);
        expect(meta.bitsPerSample, 16, reason: entry.key);
        expect(
          meta.durationSeconds,
          inInclusiveRange(entry.value.min, entry.value.max),
          reason: entry.key,
        );
        expect(meta.durationSeconds, lessThan(30.0), reason: entry.key);
      }
    });
  });

  group('IosAlarmKitService & MethodChannel bridge', () {
    test('resumePositionForSoundKey maps sela and feraciye to phrase continuation points', () {
      expect(
        IosAlarmKitService.resumePositionForSoundKey('sela'),
        const Duration(milliseconds: 19400),
      );
      expect(
        IosAlarmKitService.resumePositionForSoundKey('Salâ Sesi'),
        const Duration(milliseconds: 19400),
      );
      expect(
        IosAlarmKitService.resumePositionForSoundKey('feraciye'),
        const Duration(milliseconds: 24400),
      );
      expect(
        IosAlarmKitService.resumePositionForSoundKey('Feraciye Duası'),
        const Duration(milliseconds: 24400),
      );
      expect(
        IosAlarmKitService.resumePositionForSoundKey('ezan'),
        Duration.zero,
      );
    });

    test('schedules alarms on iOS 26+ when supported and falls back when unsupported', () async {
      IosAlarmKitService.isIosPlatform = () => true;
      final calls = <MethodCall>[];
      var nativeSupported = true;
      var scheduleSuccess = true;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'isSupported') return nativeSupported;
        if (call.method == 'scheduleAlarms') return scheduleSuccess;
        if (call.method == 'cancelAllAlarms') return true;
        return null;
      });

      expect(await IosAlarmKitService.isSupported(), isTrue);

      final requests = buildSpecialWeeklyAlarmKitRequests(
        cfg: const SpecialWeeklyPrefs(
          isFeraciyeEnabled: true,
          feraciyeMinutesBefore: 15,
          feraciyeCustomTime: '',
          feraciyeSound: 'Feraciye Duası',
          isThursdaySelaEnabled: true,
          thursdaySelaMinutesBefore: 30,
          thursdaySelaCustomTime: '',
          thursdaySelaSound: 'Salâ Sesi',
          isFridaySelaEnabled: true,
          fridaySelaMinutesBefore: 45,
          fridaySelaCustomTime: '',
          fridaySelaSound: 'Salâ Sesi',
        ),
        currentTZNow: tz.TZDateTime(tz.local, 2026, 12, 1, 10, 0),
        resolveTimingsForDate: (d) =>
            PrayerTimesService.calculateOfflinePrayerTimes('İstanbul', d),
      );

      expect(requests.length, 3);
      expect(requests[0].weekday, DateTime.thursday);
      expect(requests[0].soundFileName, 'feraciye.wav');
      expect(requests[0].payload, 'special_spiritual|feraciye');
      expect(requests[1].weekday, DateTime.thursday);
      expect(requests[1].soundFileName, 'sela.wav');
      expect(requests[1].payload, 'special_spiritual|thursday_sela');
      expect(requests[2].weekday, DateTime.friday);
      expect(requests[2].soundFileName, 'sela.wav');
      expect(requests[2].payload, 'special_spiritual|friday_sela');

      final ok = await IosAlarmKitService.scheduleLongSpiritualAlarms(requests);
      expect(ok, isTrue);
      final scheduleCall = calls.firstWhere((c) => c.method == 'scheduleAlarms');
      final argList = scheduleCall.arguments as List<dynamic>;
      expect(argList.length, 3);

      // Unsupported iOS (< 26) returns false and triggers fallback
      IosAlarmKitService.resetForTesting();
      IosAlarmKitService.isIosPlatform = () => true;
      nativeSupported = false;
      expect(await IosAlarmKitService.isSupported(), isFalse);
      expect(
        await IosAlarmKitService.scheduleLongSpiritualAlarms(requests),
        isFalse,
      );

      // Non-iOS returns false immediately
      IosAlarmKitService.resetForTesting();
      IosAlarmKitService.isIosPlatform = () => false;
      expect(await IosAlarmKitService.isSupported(), isFalse);
      expect(
        await IosAlarmKitService.scheduleLongSpiritualAlarms(requests),
        isFalse,
      );
    });

    test('initialize consumes initial payload and forwards live alarm callbacks', () async {
      IosAlarmKitService.isIosPlatform = () => true;
      final received = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'consumeInitialPayload') {
          return 'special_spiritual|feraciye';
        }
        return null;
      });

      await IosAlarmKitService.initialize(received.add);
      expect(received, ['special_spiritual|feraciye']);

      const codec = StandardMethodCodec();
      final encoded = codec.encodeMethodCall(
        const MethodCall('onAlarmPayloadTapped', 'special_spiritual|friday_sela'),
      );
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(channel.name, encoded, (_) {});
      expect(
        received,
        ['special_spiritual|feraciye', 'special_spiritual|friday_sela'],
      );
    });
  });

  group('Lock-screen action category & iOS project integration', () {
    test('createNotificationDetails sets darwinLongAudioCategory only for ezan/sela/feraciye', () {
      final sela = createNotificationDetails(
        config: resolveNotificationChannelConfig('Salâ Sesi'),
        title: 'Salâ',
      );
      final feraciye = createNotificationDetails(
        config: resolveNotificationChannelConfig('Feraciye Duası'),
        title: 'Feraciye',
      );
      final ezan = createNotificationDetails(
        config: resolveNotificationChannelConfig('Ezan Sesi'),
        title: 'Ezan',
      );
      final bulbul = createNotificationDetails(
        config: resolveNotificationChannelConfig('Bülbül Sesi'),
        title: 'Bülbül',
      );

      expect(sela.iOS?.categoryIdentifier, NotificationIds.darwinLongAudioCategory);
      expect(
        feraciye.iOS?.categoryIdentifier,
        NotificationIds.darwinLongAudioCategory,
      );
      expect(ezan.iOS?.categoryIdentifier, NotificationIds.darwinLongAudioCategory);
      expect(bulbul.iOS?.categoryIdentifier, isNull);
    });

    test('iOS project files properly declare modular Swift bridges, AlarmKit, and NSAlarmKitUsageDescription', () {
      final bridge = File('ios/Runner/ZikirceAlarmKitBridge.swift');
      expect(bridge.existsSync(), isTrue);
      final bridgeSrc = bridge.readAsStringSync();
      expect(bridgeSrc.contains('#if canImport(AlarmKit)'), isTrue);
      expect(bridgeSrc.contains('@available(iOS 26.0, *)'), isTrue);

      final pbxproj =
          File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
      for (final swiftFile in const [
        'ZikirceAlarmKitBridge.swift',
        'ZikirceAudioBackgroundBridge.swift',
        'ZikirceTvCastBridge.swift',
        'ZikirceQiblaNativeBridge.swift',
      ]) {
        final file = File('ios/Runner/$swiftFile');
        expect(file.existsSync(), isTrue, reason: swiftFile);
        expect(file.readAsLinesSync().length, lessThanOrEqualTo(400),
            reason: swiftFile);
        expect(pbxproj.contains('$swiftFile in Sources'), isTrue,
            reason: swiftFile);
      }

      final appDelegateFile = File('ios/Runner/AppDelegate.swift');
      expect(appDelegateFile.readAsLinesSync().length, lessThanOrEqualTo(120));
      final appDelegate = appDelegateFile.readAsStringSync();
      expect(appDelegate.contains('setupAlarmKitChannel'), isTrue);

      final infoPlist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(infoPlist.contains('NSAlarmKitUsageDescription'), isTrue);
    });
  });
}
