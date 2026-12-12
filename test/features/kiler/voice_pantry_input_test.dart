import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organicscore/core/theme/app_theme.dart';
import 'package:organicscore/features/kiler/domain/kiler_models.dart';
import 'package:organicscore/features/kiler/domain/voice_pantry_input_service.dart';
import 'package:organicscore/features/kiler/presentation/widgets/voice_pantry_mic_button.dart';

class _FakeVoiceDriver implements VoiceSpeechDriver {
  final bool available;
  final String? transcript;

  const _FakeVoiceDriver({required this.available, this.transcript});

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<String?> listenTurkish({required String prompt}) async => transcript;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    VoicePantryInputService.instance.resetDriverForTesting();
  });

  group('VoicePantryInputService Unit Tests', () {
    test('parses spoken Turkish phrase into structured pantry drafts', () async {
      VoicePantryInputService.instance.setDriverForTesting(
        const _FakeVoiceDriver(
          available: true,
          transcript: '2 kg domates, yarım kilo kıyma',
        ),
      );

      final res = await VoicePantryInputService.instance.captureAndParse(
        fallbackChannel: UnbarcodedSourceChannel.manavPazar,
      );

      expect(res.status, VoiceCaptureStatus.success);
      expect(res.drafts.length, 2);
      expect(res.drafts.map((d) => d.tag), containsAll(['domates', 'kiyma']));
    });

    test('returns unavailable cleanly when speech service is missing', () async {
      VoicePantryInputService.instance.setDriverForTesting(
        const _FakeVoiceDriver(available: false),
      );

      final res = await VoicePantryInputService.instance.captureAndParse(
        fallbackChannel: UnbarcodedSourceChannel.manavPazar,
      );

      expect(res.status, VoiceCaptureStatus.unavailable);
      expect(res.drafts, isEmpty);
    });

    test('returns cancelled cleanly when user dismisses speech dialog', () async {
      VoicePantryInputService.instance.setDriverForTesting(
        const _FakeVoiceDriver(available: true, transcript: null),
      );

      final res = await VoicePantryInputService.instance.captureAndParse(
        fallbackChannel: UnbarcodedSourceChannel.manavPazar,
      );

      expect(res.status, VoiceCaptureStatus.cancelled);
      expect(res.drafts, isEmpty);
    });
  });

  group('VoicePantryMicButton Widget Tests', () {
    testWidgets('invokes callback with transcript when speech succeeds', (tester) async {
      VoicePantryInputService.instance.setDriverForTesting(
        const _FakeVoiceDriver(available: true, transcript: '1 litre süt, ekmek'),
      );

      String? captured;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Center(
              child: VoicePantryMicButton(
                onTranscriptCaptured: (text) => captured = text,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.mic_rounded));
      await tester.pumpAndSettle();

      expect(captured, '1 litre süt, ekmek');
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows warm fallback SnackBar when speech service unavailable', (tester) async {
      VoicePantryInputService.instance.setDriverForTesting(
        const _FakeVoiceDriver(available: false),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Center(
              child: VoicePantryMicButton(onTranscriptCaptured: (_) {}),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.mic_rounded));
      await tester.pumpAndSettle();

      expect(find.textContaining('Bu cihazda sesli giriş servisi bulunamadı'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
