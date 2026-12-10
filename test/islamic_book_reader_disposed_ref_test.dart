import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/features/kuran/data/islamic_book_corpus_service.dart';
import 'package:zikirce/features/kuran/presentation/screens/islamic_book_reader_screen.dart';

class _DelayedCorpusService implements IslamicBookCorpusService {
  _DelayedCorpusService({
    required this.isDownloadedCompleter,
    Completer<bool>? downloadCompleter,
  }) : _downloadCompleter = downloadCompleter;

  final Completer<bool> isDownloadedCompleter;
  final Completer<bool>? _downloadCompleter;

  @override
  String getApproxSizeLabel(String sourceKey) => '0.1 MB';

  @override
  Future<bool> isBookDownloaded(String sourceKey) =>
      isDownloadedCompleter.future;

  @override
  Future<bool> downloadBook(
    String sourceKey, {
    void Function(double progress)? onProgress,
  }) async {
    onProgress?.call(0.5);
    return await (_downloadCompleter?.future ?? Future.value(true));
  }

  @override
  Future<int?> getTotalPages(String sourceKey) async => 1;

  @override
  Future<IslamicBookPageData?> getPage(String sourceKey, int pageNo) async =>
      null;

  @override
  Future<List<IslamicBookChapterData>> getChapters(String sourceKey) async =>
      const [];

  @override
  Future<List<IslamicBookPageData>> searchBook(
    String sourceKey,
    String query, {
    int limit = 40,
  }) async =>
      const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('IslamicBookReaderScreen disposed ref guards (ZIKIRCE-14)', () {
    testWidgets(
      'completing isBookDownloaded after widget disposal does not throw StateError',
      (tester) async {
        final isDownloadedCompleter = Completer<bool>();
        final fakeCorpus = _DelayedCorpusService(
          isDownloadedCompleter: isDownloadedCompleter,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              islamicBookCorpusServiceProvider.overrideWithValue(fakeCorpus),
            ],
            child: const MaterialApp(
              home: IslamicBookReaderScreen(
                bookId: 'book_rn_ihtiyarlar_risalesi',
              ),
            ),
          ),
        );

        // Dispose the reader while _initializeBook is still awaiting ensureBookReady.
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              islamicBookCorpusServiceProvider.overrideWithValue(fakeCorpus),
            ],
            child: const MaterialApp(home: SizedBox.shrink()),
          ),
        );

        isDownloadedCompleter.complete(true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'completing downloadBook (success and failure) after disposal does not throw StateError',
      (tester) async {
        for (final downloadResult in <bool>[true, false]) {
          final isDownloadedCompleter = Completer<bool>();
          final downloadCompleter = Completer<bool>();
          final fakeCorpus = _DelayedCorpusService(
            isDownloadedCompleter: isDownloadedCompleter,
            downloadCompleter: downloadCompleter,
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                islamicBookCorpusServiceProvider.overrideWithValue(fakeCorpus),
              ],
              child: const MaterialApp(
                home: IslamicBookReaderScreen(
                  bookId: 'book_rn_ihtiyarlar_risalesi',
                ),
              ),
            ),
          );

          isDownloadedCompleter.complete(false);
          await tester.pump();

          // Dispose the reader while downloadBook is still pending.
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                islamicBookCorpusServiceProvider.overrideWithValue(fakeCorpus),
              ],
              child: const MaterialApp(home: SizedBox.shrink()),
            ),
          );

          downloadCompleter.complete(downloadResult);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
