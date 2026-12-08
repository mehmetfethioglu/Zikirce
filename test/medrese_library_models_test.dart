import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/data/models/player_progress.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/features/lobby/domain/medrese_library_models.dart';
import 'package:lugat/features/runner/domain/runner_3d_bridge_models.dart';

void main() {
  test('MedreseLibraryPayload.fromState maps shelves, current book & lock rules', () {
    const packs = [
      QuotePack(
        id: 'rn_sozler',
        title: 'Sözler',
        subtitle: 'İman hakikatleri',
        authorGroup: 'Bediüzzaman Said Nursî',
        price: 0,
        iconName: 'auto_stories',
        accentHex: '#2A6B5C',
      ),
      QuotePack(
        id: 'rn_sualar',
        title: 'Şuâlar',
        subtitle: 'Tevhid delilleri',
        authorGroup: 'Bediüzzaman Said Nursî',
        price: 100,
        iconName: 'flare',
        accentHex: '#8C3B2B',
      ),
    ];

    List<PuzzleLevel> levelsFor(String packId) => [
          for (var i = 1; i <= 8; i++)
            PuzzleLevel(
              id: packId == 'rn_sozler' ? i : 100 + i,
              packId: packId,
              tier: 1,
              author: 'Bediüzzaman Said Nursî',
              source: 'Ders $i',
              template: 'Güzel {0}.',
              letters: const [],
              rows: 0,
              cols: 0,
              words: const [
                PlacedWord(
                  index: 0,
                  word: 'KALEM',
                  display: 'Kalem',
                  surface: 'kalem',
                  clue: 'Araç',
                  row: 0,
                  col: 0,
                ),
              ],
            ),
        ];

    final progress = PlayerProgress.initial().copyWith(
      selectedPackId: 'rn_sozler',
      selectedSessionQuoteCount: 4,
      unlockedPackIds: const {'rn_sozler'},
      completedLevelIds: const {1, 2, 3, 4},
      sessionStars: const {'rn_sozler:0': 3},
    );

    final payload = MedreseLibraryPayload.fromState(
      packs: packs,
      progress: progress,
      isPlusActive: false,
      levelsForPack: levelsFor,
      focusedPackId: 'rn_sozler',
      runnerBonusSeconds: 42,
    );

    expect(payload.shelves.length, 2);
    final sozler = payload.shelfById('rn_sozler')!;
    expect(sozler.unlocked, isTrue);
    expect(sozler.books.length, 2);
    expect(sozler.books[0].earnedStars, 3);
    expect(sozler.books[0].unlocked, isTrue);
    expect(sozler.books[1].isCurrent, isTrue);
    expect(sozler.books[1].unlocked, isTrue);

    final sualar = payload.shelfById('rn_sualar')!;
    expect(sualar.unlocked, isFalse);
    expect(sualar.books.every((b) => !b.unlocked), isTrue);

    final decoded = jsonDecode(payload.toJsonString()) as Map<String, dynamic>;
    expect(decoded['focusedPackId'], 'rn_sozler');
    expect(decoded['runnerBonusSeconds'], 42);
    expect((decoded['shelves'] as List).length, 2);
  });

  test('Runner3dBridgeParser parses library actions and ignores malformed payloads', () {
    final shelfEvt = Runner3dBridgeParser.tryParse(
      jsonEncode({'type': 'library', 'action': 'shelfFocused', 'packId': 'rn_lemalar'}),
    );
    expect(shelfEvt?.kind, Runner3dBridgeKind.libraryEvent);
    expect(shelfEvt?.libraryEvent?.action, MedreseLibraryBridgeAction.shelfFocused);
    expect(shelfEvt?.libraryEvent?.packId, 'rn_lemalar');

    final bookEvt = Runner3dBridgeParser.tryParse(
      jsonEncode({
        'type': 'library',
        'action': 'bookSelected',
        'packId': 'rn_sozler',
        'sessionIndex': 2,
        'sessionNumber': 3,
        'sessionKey': 'rn_sozler:2',
      }),
    );
    expect(bookEvt?.libraryEvent?.action, MedreseLibraryBridgeAction.bookSelected);
    expect(bookEvt?.libraryEvent?.sessionIndex, 2);
    expect(bookEvt?.libraryEvent?.sessionKey, 'rn_sozler:2');

    final lockedBookEvt = Runner3dBridgeParser.tryParse(
      jsonEncode({
        'type': 'library',
        'action': 'lockedBookTapped',
        'packId': 'rn_sozler',
        'sessionNumber': 4,
      }),
    );
    expect(lockedBookEvt?.libraryEvent?.action, MedreseLibraryBridgeAction.lockedBookTapped);
    expect(lockedBookEvt?.libraryEvent?.sessionNumber, 4);

    final invalid = Runner3dBridgeParser.tryParse(
      jsonEncode({'type': 'library', 'action': 'unknownAction', 'packId': 'rn_sozler'}),
    );
    expect(invalid, isNull);
  });
}
