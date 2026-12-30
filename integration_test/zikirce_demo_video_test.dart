import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/app/router/app_router.dart';
import 'package:zikirce/core/providers/tv_mode_provider.dart';
import 'package:zikirce/core/services/friday_greeting_service.dart';
import 'package:zikirce/main.dart' as app;

class _DemoChapter {
  final String id;
  final String title;
  final String route;
  final int settleMs;
  final int holdMs;
  final bool scrollGentle;
  final int tapCounterCount;

  const _DemoChapter({
    required this.id,
    required this.title,
    required this.route,
    this.settleMs = 1500,
    this.holdMs = 2600,
    this.scrollGentle = false,
    this.tapCounterCount = 0,
  });
}

const List<_DemoChapter> _demoChapters = [
  _DemoChapter(
    id: '01_dashboard',
    title: 'Ana Panel',
    route: '/',
    settleMs: 1800,
    holdMs: 2600,
    scrollGentle: true,
  ),
  _DemoChapter(
    id: '02_prayer_times',
    title: 'Namaz Vakitleri',
    route: '/namaz',
    settleMs: 1500,
    holdMs: 2600,
    scrollGentle: true,
  ),
  _DemoChapter(
    id: '03_qibla_3d',
    title: '3B Kıble Pusulası',
    route: '/qibla',
    settleMs: 2500,
    holdMs: 3200,
  ),
  _DemoChapter(
    id: '04_kuran_hub',
    title: "Çevrimdışı Kur'an Merkezi",
    route: '/kuran',
    settleMs: 1500,
    holdMs: 2400,
    scrollGentle: true,
  ),
  _DemoChapter(
    id: '05_mushaf',
    title: 'Diyanet Mushaf',
    route: '/mushaf?page=1',
    settleMs: 1800,
    holdMs: 2600,
  ),
  _DemoChapter(
    id: '06_kulliyat',
    title: '40 Cilt Külliyat & Tefsir',
    route: '/kulliyat',
    settleMs: 2000,
    holdMs: 2600,
    scrollGentle: true,
  ),
  _DemoChapter(
    id: '07_irfan_meydani',
    title: 'İrfan Meydanı',
    route: '/irfan',
    settleMs: 1500,
    holdMs: 2600,
    scrollGentle: true,
  ),
  _DemoChapter(
    id: '08_zikirmatik',
    title: 'Akıllı Zikirmatik',
    route: '/zikir',
    settleMs: 1400,
    holdMs: 1800,
    tapCounterCount: 4,
  ),
];

void _emit(String line) {
  // ignore: avoid_print
  print(line);
}

Future<void> _pumpFor(
  WidgetTester tester,
  int totalMs, {
  int stepMs = 150,
}) async {
  final steps = (totalMs / stepMs).ceil().clamp(1, 200);
  for (var i = 0; i < steps; i++) {
    await tester.pump(Duration(milliseconds: stepMs));
  }
}

Future<void> _dismissOverlayPrompts(WidgetTester tester) async {
  const candidates = [
    'Daha Sonra',
    'İzin Verme',
    'Reddet',
    'Kapat',
    'Tamam',
    'Anladım',
    'Not Now',
    'Later',
    'Close',
    'OK',
  ];
  for (var pass = 0; pass < 3; pass++) {
    var tapped = false;
    for (final label in candidates) {
      final finder = find.text(label);
      if (finder.hitTestable().evaluate().isNotEmpty) {
        try {
          await tester.tap(finder.first);
          await _pumpFor(tester, 450);
          tapped = true;
          break;
        } catch (_) {}
      }
    }
    if (!tapped) break;
  }
}

Future<void> _seedCleanPreferences() async {
  final prefs = await SharedPreferences.getInstance();
  final todayKey = FridayGreetingService.formatDateKey(DateTime.now());
  await prefs.setBool('IsOnboardingCompleted', true);
  await prefs.setBool(TvModeService.prefsKey, false);
  await prefs.setInt('Changelog_LastSeenVersionCode', 999);
  await prefs.setString('SelectedLanguage', 'tr');
  await prefs.setString('AppLanguage', 'tr');
  await prefs.setString('SelectedCity', 'İstanbul');
  await prefs.setString(FridayGreetingService.prefKeyLastShownDate, todayKey);
  await prefs.setString('LastProcessedKazaDate', todayKey);
  for (final name in const ['Sabah', 'Öğle', 'İkindi', 'Akşam', 'Yatsı']) {
    await prefs.setBool('${name}NotificationEnabled', false);
  }
}

Future<void> _runChapterActions(
  WidgetTester tester,
  _DemoChapter chapter,
) async {
  if (chapter.tapCounterCount > 0) {
    final size = tester.view.physicalSize / tester.view.devicePixelRatio;
    final center = Offset(size.width / 2, size.height * 0.54);
    for (var i = 0; i < chapter.tapCounterCount; i++) {
      await tester.tapAt(center);
      await _pumpFor(tester, 450, stepMs: 150);
    }
    await _pumpFor(tester, 1800);
    return;
  }
  if (chapter.scrollGentle) {
    final size = tester.view.physicalSize / tester.view.devicePixelRatio;
    await tester.dragFrom(
      Offset(size.width / 2, size.height * 0.72),
      Offset(0, -size.height * 0.28),
    );
    await _pumpFor(tester, 1200);
    await tester.dragFrom(
      Offset(size.width / 2, size.height * 0.36),
      Offset(0, size.height * 0.24),
    );
    await _pumpFor(tester, 900);
  }
}

Future<void> _captureOptionalTvRahleScreenshot(WidgetTester tester) async {
  try {
    appRouter.go('/');
    await _pumpFor(tester, 900);
    final navCtx = appRootNavigatorKey.currentContext;
    if (navCtx == null || !navCtx.mounted) return;
    final container = ProviderScope.containerOf(navCtx, listen: false);
    await container.read(isTvModeProvider.notifier).setTvMode(true);
    await _pumpFor(tester, 2500);
    _emit('DEMO_SHOT:09_tv_rahle_mode');
    _emit('DEMO_TV_RAHLE_OK');
    await container.read(isTvModeProvider.notifier).setTvMode(false);
    await _pumpFor(tester, 600);
  } catch (e) {
    _emit('DEMO_TV_RAHLE_SKIP:$e');
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    'Zikirce Emulator Demo Video Tour',
    timeout: const Timeout(Duration(minutes: 6)),
    (WidgetTester tester) async {
      await _seedCleanPreferences();
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        final msg = details.exceptionAsString().split('\n').first;
        _emit('[DemoTour] Ignored FlutterError: $msg');
      };

      try {
        app.main(<String>[]);
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 250));
          if (tester.any(find.byType(MaterialApp))) break;
        }
        await _pumpFor(tester, 3200, stepMs: 200);
        await _dismissOverlayPrompts(tester);

        _emit('DEMO_VIDEO_START');
        await _pumpFor(tester, 600);

        for (final chapter in _demoChapters) {
          final startMs = DateTime.now().millisecondsSinceEpoch;
          try {
            appRouter.go(chapter.route);
            await _pumpFor(tester, chapter.settleMs);
            await _dismissOverlayPrompts(tester);
            _emit('DEMO_SHOT:${chapter.id}');
            await _pumpFor(tester, chapter.holdMs);
            await _runChapterActions(tester, chapter);
          } catch (e) {
            _emit('[DemoTour] Chapter error (${chapter.id}): $e');
          }
          final endMs = DateTime.now().millisecondsSinceEpoch;
          _emit('DEMO_MARKER:${jsonEncode({
            'id': chapter.id,
            'title': chapter.title,
            'route': chapter.route,
            'start_epoch_ms': startMs,
            'end_epoch_ms': endMs,
            'screenshot': '${chapter.id}.png',
          })}');
        }

        await _pumpFor(tester, 600);
        _emit('DEMO_VIDEO_END');

        // Keep vertical MP4 portrait-only; grab TV Rahle Mode as separate PNG.
        await _captureOptionalTvRahleScreenshot(tester);
      } finally {
        FlutterError.onError = originalOnError;
        binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;
        await tester.pump();
      }
    },
  );
}
