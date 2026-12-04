import 'dart:io';
import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  await integrationDriver(
    onScreenshot: (
      String screenshotName,
      List<int> screenshotBytes, [
      Map<String, Object?>? args,
    ]) async {
      final outDir = Directory('build/showcase_output/screenshots');
      if (!outDir.existsSync()) {
        outDir.createSync(recursive: true);
      }
      final file = File('${outDir.path}/$screenshotName.png');
      file.writeAsBytesSync(screenshotBytes);
      stdout.writeln('SHOWCASE_SCREENSHOT_SAVED:${file.path}');
      return true;
    },
  );
}
