import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/features/runner/presentation/runner_3d_bridge_handle.dart';

void main() {
  group('Runner3dBridgeHandle lifecycle & serialization', () {
    test('blocks JS dispatch while backgrounded and replays deferred state on resume', () async {
      final calls = <String>[];
      final handle = Runner3dBridgeHandle()
        ..attachExecutor((script) async => calls.add(script))
        ..markReady();

      handle.setBackgrounded(true);
      handle.setPaused(true);
      handle.startRun(45, 120);
      await handle.pendingQueue;

      expect(calls, isEmpty);

      handle.setBackgrounded(false);
      await handle.pendingQueue;

      expect(calls, [
        'window.CuhelaRunner?.setPaused(true);',
        'window.CuhelaRunner?.startRun(45, 120);',
      ]);
    });

    test('serializes concurrent JS scripts strictly in FIFO order', () async {
      final started = <String>[];
      final firstGate = Completer<void>();
      final handle = Runner3dBridgeHandle()
        ..attachExecutor((script) async {
          started.add(script);
          if (script.contains('setPaused')) {
            await firstGate.future;
          }
        })
        ..markReady();

      handle.setPaused(true);
      handle.startRun(30, 0);
      await Future<void>.delayed(Duration.zero);

      expect(started, ['window.CuhelaRunner?.setPaused(true);']);

      firstGate.complete();
      await handle.pendingQueue;

      expect(started, [
        'window.CuhelaRunner?.setPaused(true);',
        'window.CuhelaRunner?.startRun(30, 0);',
      ]);
    });

    test('cancels queued follow-up scripts on background or detach epoch change', () async {
      final calls = <String>[];
      final inFlightGate = Completer<void>();
      final handle = Runner3dBridgeHandle()
        ..attachExecutor((script) async {
          calls.add(script);
          await inFlightGate.future;
        })
        ..markReady();

      handle.enterMedreseLibrary('{"pack":"alfa"}');
      handle.focusMedreseShelf('alfa');
      await Future<void>.delayed(Duration.zero);
      expect(calls.length, 1);

      handle.setBackgrounded(true);
      inFlightGate.complete();
      await handle.pendingQueue;

      expect(calls.length, 1);

      // Re-backgrounded & detached should never dispatch anything further.
      handle.setBackgrounded(false);
      handle.detach();
      handle.startRun(20, 10);
      await handle.pendingQueue;

      expect(calls.length, 1);
    });

    test('swallows executor errors safely and resumes cleanly after re-attach', () async {
      var shouldThrow = true;
      final calls = <String>[];
      final handle = Runner3dBridgeHandle()
        ..attachExecutor((script) async {
          if (shouldThrow) throw StateError('WKWebView terminated');
          calls.add(script);
        })
        ..markReady();

      handle.setPaused(true);
      await handle.pendingQueue;
      expect(calls, isEmpty);

      shouldThrow = false;
      handle.resetToIdle(30, 50);
      await handle.pendingQueue;
      expect(calls, ['window.CuhelaRunner?.resetToIdle(30, 50);']);

      handle.detach();
      handle.startRun(15, 50);
      await handle.pendingQueue;
      expect(calls.length, 1);

      handle.attachExecutor((script) async => calls.add('reattached:$script'));
      handle.markReady();
      await handle.pendingQueue;
      expect(calls.last, 'reattached:window.CuhelaRunner?.startRun(15, 50);');
    });
  });
}
