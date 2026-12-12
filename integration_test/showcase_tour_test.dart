import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/app/router/app_router.dart';
import 'package:zikirce/core/services/friday_greeting_service.dart';
import 'package:zikirce/main.dart' as app;

class _ShowcaseChapter {
  final String id;
  final String title;
  final String route;
  final bool tapCounter;
  final bool closeSheetAfter;
  final bool scrollDown;
  final String customFlow;

  const _ShowcaseChapter({
    required this.id,
    required this.title,
    required this.route,
    this.tapCounter = false,
    this.closeSheetAfter = false,
    this.scrollDown = true,
    this.customFlow = '',
  });
}

const String _featureFilterEnv =
    String.fromEnvironment('FEATURE_FILTER', defaultValue: 'all');

const List<_ShowcaseChapter> _chapters = [
  _ShowcaseChapter(
    id: '01_dashboard',
    title: 'Bismillah Ana Ekran',
    route: '/',
  ),
  _ShowcaseChapter(
    id: '02_zikir_counter',
    title: 'Akıllı Zikirmatik',
    route: '/zikir',
    tapCounter: true,
    scrollDown: false,
  ),
  _ShowcaseChapter(
    id: '03_zikir_list',
    title: 'Zikir Listesi & Seçim',
    route: '/zikir?openSheet=1',
    closeSheetAfter: true,
    scrollDown: false,
  ),
  _ShowcaseChapter(
    id: '04_prayer_times',
    title: 'Namaz Vakitleri & Kaza',
    route: '/namaz',
  ),
  _ShowcaseChapter(
    id: '05_qibla',
    title: 'Kıble Pusulası',
    route: '/qibla',
    scrollDown: false,
  ),
  _ShowcaseChapter(
    id: '06_kuran_hub',
    title: "Kur'an-ı Kerim Hub",
    route: '/kuran',
  ),
  _ShowcaseChapter(
    id: '07_mushaf',
    title: 'Diyanet Mushaf Okuyucu',
    route: '/mushaf?page=1',
    scrollDown: false,
  ),
  _ShowcaseChapter(
    id: '08_mukabele',
    title: 'Mukabele & Hatim',
    route: '/mukabele?page=1&juz=1',
    scrollDown: false,
  ),
  _ShowcaseChapter(
    id: '09_ezber',
    title: 'Sure & Dua Ezber',
    route: '/ezber',
  ),
  _ShowcaseChapter(
    id: '10_irfan',
    title: 'İrfan Meydanı & Farzlar',
    route: '/irfan',
  ),
  _ShowcaseChapter(
    id: '11_fiqh',
    title: 'Fıkıh & İlmihal Kütüphanesi',
    route: '/fiqh',
  ),
  _ShowcaseChapter(
    id: '12_kulliyat',
    title: 'İslami Külliyat & Tefsir',
    route: '/kulliyat',
  ),
  _ShowcaseChapter(
    id: '13_stats',
    title: 'İstatistikler & Seri',
    route: '/stats',
  ),
  _ShowcaseChapter(
    id: '14_settings',
    title: 'Ayarlar, Tema & Widgetlar',
    route: '/settings',
  ),
  _ShowcaseChapter(
    id: '15_kaza_manager',
    title: 'Oruç ve Namaz Kaza Yönetimi',
    route: '/namaz',
    scrollDown: false,
    customFlow: 'kaza_manager',
  ),
  _ShowcaseChapter(
    id: '16_oruc_takibi',
    title: 'Ramazan Oruç & Nafile Takibi',
    route: '/namaz?tab=2',
    scrollDown: false,
    customFlow: 'oruc_takibi',
  ),
];

Future<void> _scrollVerticalUntilFound(
  WidgetTester tester,
  Finder target, {
  int maxDrags = 6,
}) async {
  final size = tester.view.physicalSize / tester.view.devicePixelRatio;
  for (var i = 0; i < maxDrags; i++) {
    if (target.hitTestable().evaluate().isNotEmpty) {
      break;
    }
    await tester.dragFrom(
      Offset(size.width / 2, size.height * 0.72),
      Offset(0, -size.height * 0.42),
    );
    await _pumpFrames(tester, 3);
  }
}

Future<void> _runKazaManagerFlow(WidgetTester tester, String chapterId) async {
  final settingsFinder = find.byIcon(Icons.settings_rounded);
  await _scrollVerticalUntilFound(tester, settingsFinder);
  if (settingsFinder.evaluate().isNotEmpty) {
    await tester.tap(settingsFinder.first);
    await _pumpFrames(tester, 8);
  }
  _emit('SHOWCASE_SHOT:$chapterId');
  await _pumpFrames(tester, 4);

  final addFinder = find.byIcon(Icons.add_circle_rounded);
  for (var i = 0; i < 3; i++) {
    if (addFinder.evaluate().isNotEmpty) {
      await tester.tap(addFinder.first);
      await _pumpFrames(tester, 4);
    }
  }
  final removeFinder = find.byIcon(Icons.remove_circle_outline_rounded);
  if (removeFinder.evaluate().isNotEmpty) {
    await tester.tap(removeFinder.first);
    await _pumpFrames(tester, 5);
  }
  final navContext = appRootNavigatorKey.currentContext;
  if (navContext != null && navContext.mounted) {
    await Navigator.of(navContext).maybePop();
    await _pumpFrames(tester, 4);
  }
}

Future<void> _runOrucTakibiFlow(WidgetTester tester, String chapterId) async {
  final ramadanPill = find.textContaining('Ramazan');
  if (ramadanPill.evaluate().isNotEmpty) {
    await _scrollVerticalUntilFound(tester, ramadanPill, maxDrags: 3);
    if (ramadanPill.hitTestable().evaluate().isNotEmpty) {
      await tester.tap(ramadanPill.first);
      await _pumpFrames(tester, 5);
    }
  }
  final excusedFinder = find.text('Mazeretli');
  await _scrollVerticalUntilFound(tester, excusedFinder, maxDrags: 5);
  if (excusedFinder.hitTestable().evaluate().isNotEmpty) {
    await tester.tap(excusedFinder.first);
    await _pumpFrames(tester, 6);
  }
  _emit('SHOWCASE_SHOT:$chapterId');
  await _pumpFrames(tester, 5);

  final fastedFinder = find.text('Tutuldu');
  if (fastedFinder.hitTestable().evaluate().isNotEmpty) {
    await tester.tap(fastedFinder.first);
    await _pumpFrames(tester, 5);
  }

  final ucAylarPill = find.textContaining('Üç Aylar');
  final size = tester.view.physicalSize / tester.view.devicePixelRatio;
  for (var i = 0; i < 4 && ucAylarPill.hitTestable().evaluate().isEmpty; i++) {
    await tester.dragFrom(
      Offset(size.width / 2, size.height * 0.35),
      Offset(0, size.height * 0.35),
    );
    await _pumpFrames(tester, 3);
  }
  if (ucAylarPill.hitTestable().evaluate().isNotEmpty) {
    await tester.tap(ucAylarPill.first);
    await _pumpFrames(tester, 5);
  }
  final nafileFinder = find.text('Bugün Nafile Oruç Tuttum');
  await _scrollVerticalUntilFound(tester, nafileFinder, maxDrags: 5);
  if (nafileFinder.hitTestable().evaluate().isNotEmpty) {
    await tester.tap(nafileFinder.first);
    await _pumpFrames(tester, 7);
  }
}

void _emit(String line) {
  // ignore: avoid_print
  print(line);
}

Future<void> _dismissOverlayPrompts(WidgetTester tester) async {
  for (var pass = 0; pass < 3; pass++) {
    var tapped = false;
    for (final label in const [
      'Daha Sonra Hatırlat',
      'Daha sonra hatırlat',
      'Hayır, Ekleme',
      'Hayır, ekleme',
      'Hayır, kılmadım',
      'Harika, Keşfet!',
    ]) {
      final finder = find.text(label);
      if (finder.evaluate().isNotEmpty) {
        await tester.tap(finder.first);
        await _pumpFrames(tester, 4);
        tapped = true;
      }
    }
    if (!tapped) break;
  }
}

Future<void> _pumpFrames(
  WidgetTester tester,
  int count, {
  Duration step = const Duration(milliseconds: 250),
}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(step);
  }
}

List<_ShowcaseChapter> _resolveActiveChapters() {
  final raw = _featureFilterEnv.trim().toLowerCase();
  if (raw.isEmpty || raw == 'all') return _chapters;
  final tokens =
      raw.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty).toList();
  final matched = _chapters
      .where((c) => tokens.any((tok) =>
          c.id.toLowerCase().contains(tok) ||
          c.route.toLowerCase().contains(tok)))
      .toList();
  return matched.isEmpty ? _chapters : matched;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    'Zikirce Full Feature Showcase Tour',
    timeout: const Timeout(Duration(minutes: 6)),
    (WidgetTester tester) async {
      final prefs = await SharedPreferences.getInstance();
      final todayKey = FridayGreetingService.formatDateKey(DateTime.now());
      await prefs.setBool('IsOnboardingCompleted', true);
      await prefs.setInt('Changelog_LastSeenVersionCode', 999);
      await prefs.setString('SelectedLanguage', 'tr');
      await prefs.setString('AppLanguage', 'tr');
      await prefs.setString('SelectedCity', 'İstanbul');
      await prefs.setString(
        FridayGreetingService.prefKeyLastShownDate,
        todayKey,
      );
      await prefs.setString('LastProcessedKazaDate', todayKey);
      for (final prayerName in const ['Sabah', 'Öğle', 'İkindi', 'Akşam', 'Yatsı']) {
        await prefs.setBool('${prayerName}NotificationEnabled', false);
      }

      final originalOnError = FlutterError.onError;
      final originalErrorWidgetBuilder = ErrorWidget.builder;
      FlutterError.onError = (FlutterErrorDetails details) {
        _emit('[ShowcaseTour] Ignored FlutterError: ${details.exceptionAsString().split('\n').first}');
      };

      try {
        app.main(<String>[]);
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 250));
          if (tester.any(find.byType(MaterialApp))) {
            break;
          }
        }
        await _pumpFrames(tester, 16);
        await _dismissOverlayPrompts(tester);

        _emit('SHOWCASE_TOUR_START');
        await _pumpFrames(tester, 4);

        final chapters = _resolveActiveChapters();

        for (final chapter in chapters) {
          final startMs = DateTime.now().millisecondsSinceEpoch;
          try {
            appRouter.go(chapter.route);
            await _pumpFrames(tester, 6);
            if (!chapter.closeSheetAfter) {
              await _dismissOverlayPrompts(tester);
            }

            if (chapter.customFlow == 'kaza_manager') {
              await _runKazaManagerFlow(tester, chapter.id);
            } else if (chapter.customFlow == 'oruc_takibi') {
              await _runOrucTakibiFlow(tester, chapter.id);
            } else {
              _emit('SHOWCASE_SHOT:${chapter.id}');
              await _pumpFrames(tester, 4);

              if (chapter.tapCounter) {
                final size = tester.view.physicalSize / tester.view.devicePixelRatio;
                final center = Offset(size.width / 2, size.height * 0.54);
                for (var i = 0; i < 3; i++) {
                  await tester.tapAt(center);
                  await _pumpFrames(
                    tester,
                    3,
                    step: const Duration(milliseconds: 220),
                  );
                }
              } else if (chapter.scrollDown) {
                final size = tester.view.physicalSize / tester.view.devicePixelRatio;
                await tester.dragFrom(
                  Offset(size.width / 2, size.height * 0.72),
                  Offset(0, -size.height * 0.25),
                );
                await _pumpFrames(tester, 4);
              } else {
                await _pumpFrames(tester, 4);
              }

              if (chapter.closeSheetAfter) {
                final navContext = appRootNavigatorKey.currentContext;
                if (navContext != null && navContext.mounted) {
                  await Navigator.of(navContext).maybePop();
                  await _pumpFrames(tester, 3);
                }
              }
            }
          } catch (e) {
            _emit('[ShowcaseTour] Chapter error (${chapter.id}): $e');
          }

          final endMs = DateTime.now().millisecondsSinceEpoch;
          final marker = jsonEncode({
            'id': chapter.id,
            'title': chapter.title,
            'route': chapter.route,
            'start_epoch_ms': startMs,
            'end_epoch_ms': endMs,
            'screenshot': '${chapter.id}.png',
          });
          _emit('SHOWCASE_MARKER:$marker');
        }

        await _pumpFrames(tester, 4);
        _emit('SHOWCASE_TOUR_END');
      } finally {
        FlutterError.onError = originalOnError;
        ErrorWidget.builder = originalErrorWidgetBuilder;
        binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;
        await tester.pump();
      }
    },
  );
}
