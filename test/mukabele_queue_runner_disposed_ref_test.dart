import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/services/quran_page_repository.dart';
import 'package:zikirce/features/hatim/data/mukabele_audio_source_repository.dart';
import 'package:zikirce/features/hatim/domain/mukabele_playback_models.dart';
import 'package:zikirce/features/hatim/providers/mukabele_queue_runner.dart';
import 'package:zikirce/features/hatim/providers/mukabele_word_sync_clock.dart';

class _FakeAbortingAudioPlayer implements AudioPlayer {
  _FakeAbortingAudioPlayer(this.setAudioSourceCompleter);

  final Completer<void> setAudioSourceCompleter;

  @override
  bool get playing => false;

  @override
  ProcessingState get processingState => ProcessingState.idle;

  @override
  Duration? get duration => null;

  @override
  Duration get position => Duration.zero;

  @override
  Future<void> setLoopMode(LoopMode mode) async {}

  @override
  Future<Duration?> setAudioSource(
    AudioSource source, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
  }) async {
    await setAudioSourceCompleter.future;
    return null;
  }

  @override
  Future<void> setSpeed(double speed) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> play() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMukabeleRepo extends MukabeleAudioSourceRepository {
  int resolveCallCount = 0;

  @override
  Future<AudioSource> resolveAyahAudioSource({
    required int surahId,
    required int ayahId,
    required int pageId,
    required bool useFallbackCdn,
  }) async {
    resolveCallCount++;
    return AudioSource.uri(Uri.parse('https://example.com/001001.mp3'));
  }

  @override
  void prefetchUpcomingVerses(
    List<QuranAyatModel> verses,
    int fromVerseIndex,
    int currentPage,
  ) {}

  @override
  void prefetchBesmele() {}
}

class _RefHostWidget extends ConsumerStatefulWidget {
  const _RefHostWidget({required this.onReady});

  final void Function(WidgetRef ref) onReady;

  @override
  ConsumerState<_RefHostWidget> createState() => _RefHostWidgetState();
}

class _RefHostWidgetState extends ConsumerState<_RefHostWidget> {
  @override
  void initState() {
    super.initState();
    widget.onReady(ref);
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

MukabeleQueueRunner _createRunner({
  required WidgetRef ref,
  required AudioPlayer player,
  required MukabeleAudioSourceRepository repo,
  required bool Function() isDisposed,
}) {
  final verse = QuranAyatModel(
    id: 1,
    sureId: 1,
    ayetId: 1,
    ayetNumber: '1',
    ayetText: 'بِسْمِ اللّٰهِ',
    page: 1,
  );
  var snapshot = MukabelePlaybackSnapshot(
    currentPage: 1,
    pageVerses: [verse],
  );
  return MukabeleQueueRunner(
    ref: ref,
    player: player,
    clock: MukabeleWordSyncClock(),
    repo: repo,
    getState: () => snapshot,
    emitState: (next) => snapshot = next,
    isDisposed: isDisposed,
    getEffectiveTvOffsetMs: () => 0,
    isMushafView: () => true,
    isMealOnlyView: () => false,
    onScrollToActiveWord: () {},
    onScrollToActiveVerse: ({required bool preferActiveWord}) {},
    onPageCompleted: () async {},
    parsePureWords: (text) => text.split(' '),
  )
    ..playlistItems = const [
      MukabeleQueueItemMeta(verseIndex: 0, isBesmele: false),
    ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('MukabeleQueueRunner disposed ref guards (ZIKIRCE-15)', () {
    testWidgets(
      'aborted setAudioSource after dispose + cancelPending does not retry or touch disposed ref',
      (tester) async {
        late WidgetRef hostRef;
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: _RefHostWidget(onReady: (r) => hostRef = r),
            ),
          ),
        );

        final completer = Completer<void>();
        final player = _FakeAbortingAudioPlayer(completer);
        final repo = _FakeMukabeleRepo();
        var disposed = false;

        final runner = _createRunner(
          ref: hostRef,
          player: player,
          repo: repo,
          isDisposed: () => disposed,
        );

        final playFuture = runner.playQueueItem(0);
        await tester.pump();

        // Unmount the ConsumerStatefulWidget so hostRef is genuinely disposed.
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: SizedBox.shrink()),
          ),
        );
        disposed = true;
        runner.cancelPending();

        completer.completeError(Exception('Connection aborted'));
        await playFuture;

        expect(repo.resolveCallCount, equals(1));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'aborted setAudioSource with isDisposed alone (without cancelPending) blocks fallback retry',
      (tester) async {
        late WidgetRef hostRef;
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: _RefHostWidget(onReady: (r) => hostRef = r),
            ),
          ),
        );

        final completer = Completer<void>();
        final player = _FakeAbortingAudioPlayer(completer);
        final repo = _FakeMukabeleRepo();
        var disposed = false;

        final runner = _createRunner(
          ref: hostRef,
          player: player,
          repo: repo,
          isDisposed: () => disposed,
        );

        final playFuture = runner.playQueueItem(0);
        await tester.pump();

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: SizedBox.shrink()),
          ),
        );
        disposed = true;

        completer.completeError(Exception('Connection aborted'));
        await playFuture;

        expect(repo.resolveCallCount, equals(1));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'playQueueItem and buildAndPlayPageQueue return immediately when already disposed',
      (tester) async {
        late WidgetRef hostRef;
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: _RefHostWidget(onReady: (r) => hostRef = r),
            ),
          ),
        );

        final player = _FakeAbortingAudioPlayer(Completer<void>());
        final repo = _FakeMukabeleRepo();
        var disposed = false;

        final runner = _createRunner(
          ref: hostRef,
          player: player,
          repo: repo,
          isDisposed: () => disposed,
        );

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: SizedBox.shrink()),
          ),
        );
        disposed = true;

        await runner.playQueueItem(0);
        await runner.buildAndPlayPageQueue(0, includeInitialBesmele: true);

        expect(repo.resolveCallCount, equals(0));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
