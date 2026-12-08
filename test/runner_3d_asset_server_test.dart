import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/features/runner/data/runner_3d_asset_server.dart';
import 'package:lugat/features/runner/domain/runner_3d_bridge_models.dart';
import 'package:lugat/features/runner/domain/runner_models.dart';
import 'package:lugat/features/runner/domain/runner_predator_catalog.dart';

class _FakeAssetBundle extends CachingAssetBundle {
  _FakeAssetBundle(this._files);

  final Map<String, Uint8List> _files;

  @override
  Future<ByteData> load(String key) async {
    final data = _files[key];
    if (data == null) throw StateError('Missing fake asset: $key');
    return ByteData.sublistView(data);
  }
}

void main() {
  group('Runner3dAssetServer', () {
    test('serves html, js, and binary glb over loopback with correct mime types', () async {
      final server = Runner3dAssetServer(
        bundle: _FakeAssetBundle({
          'assets/runner_3d/index.html': Uint8List.fromList(utf8.encode('<html>ok</html>')),
          'assets/runner_3d/runner_game.js': Uint8List.fromList(utf8.encode('console.log(1);')),
          'assets/runner_3d/models/coin.glb': Uint8List.fromList([0x67, 0x6C, 0x54, 0x46]),
        }),
      );
      addTearDown(server.dispose);

      final entryUri = await server.start();
      expect(entryUri.host, '127.0.0.1');
      expect(entryUri.path, '/index.html');

      final client = HttpClient();
      addTearDown(client.close);

      final htmlReq = await client.getUrl(entryUri);
      final htmlRes = await htmlReq.close();
      expect(htmlRes.statusCode, HttpStatus.ok);
      expect(htmlRes.headers.contentType?.mimeType, 'text/html');
      expect(await utf8.decodeStream(htmlRes), '<html>ok</html>');

      final glbUri = entryUri.replace(path: '/models/coin.glb');
      final glbReq = await client.getUrl(glbUri);
      final glbRes = await glbReq.close();
      expect(glbRes.statusCode, HttpStatus.ok);
      expect(glbRes.headers.contentType?.mimeType, 'model/gltf-binary');

      final missingUri = entryUri.replace(path: '/missing.glb');
      final missingRes = await (await client.getUrl(missingUri)).close();
      expect(missingRes.statusCode, HttpStatus.notFound);

      final traversalUri = entryUri.replace(path: '/models/%5csecret.txt');
      final traversalRes = await (await client.getUrl(traversalUri)).close();
      expect(traversalRes.statusCode, HttpStatus.forbidden);

      final rawSock = await Socket.connect('127.0.0.1', entryUri.port);
      rawSock.write('GET /../secret.txt HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n');
      final rawResp = await utf8.decodeStream(rawSock);
      await rawSock.close();
      expect(rawResp, anyOf(startsWith('HTTP/1.1 403'), startsWith('HTTP/1.1 404')));

      final restartedUri = await server.restart();
      expect(server.isRunning, isTrue);
      final afterRestart = await (await client.getUrl(restartedUri)).close();
      expect(afterRestart.statusCode, HttpStatus.ok);
    });
  });

  group('Runner3dBridgeParser', () {
    test('parses ready, contextLost, hud, event, and finished bridge messages cleanly', () {
      final ready = Runner3dBridgeParser.tryParse('{"type":"ready"}');
      expect(ready?.kind, Runner3dBridgeKind.ready);

      final lost = Runner3dBridgeParser.tryParse('{"type":"contextLost"}');
      expect(lost?.kind, Runner3dBridgeKind.contextLost);

      final evt = Runner3dBridgeParser.tryParse('{"type":"event","name":"coin"}');
      expect(evt?.kind, Runner3dBridgeKind.event);
      expect(evt?.eventName, 'coin');

      final hud = Runner3dBridgeParser.tryParse(
        '{"type":"hud","phase":"sanctuaryApproaching","distanceMeters":812,"remainingRunSeconds":6,"coinsCollected":9,"predatorKind":"dragon"}',
      );
      expect(hud?.kind, Runner3dBridgeKind.hud);
      expect(hud?.snapshot?.phase, RunnerPhase.sanctuaryApproaching);
      expect(hud?.snapshot?.distanceMeters, 812);
      expect(hud?.snapshot?.remainingRunSeconds, 6);
      expect(hud?.snapshot?.coinsCollected, 9);
      expect(hud?.snapshot?.predatorKind, PredatorKind.dragon);

      final fin = Runner3dBridgeParser.tryParse(
        '{"type":"finished","phase":"reachedSanctuary","distanceMeters":420,"coinsCollected":5,"remainingRunSeconds":2,"predatorKind":"tiger"}',
      );
      expect(fin?.kind, Runner3dBridgeKind.finished);
      expect(fin?.snapshot?.isFinished, isTrue);
      expect(fin?.snapshot?.predatorKind, PredatorKind.tiger);

      expect(Runner3dBridgeParser.tryParse('not json'), isNull);
    });
  });
}
