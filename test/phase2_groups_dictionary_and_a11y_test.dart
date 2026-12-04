import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lugat/core/config/cloud_config.dart';
import 'package:lugat/core/theme/app_palette.dart';
import 'package:lugat/data/models/daily_challenge_models.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/league_models.dart';
import 'package:lugat/data/models/player_progress.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/services/cloud_sync_service.dart';
import 'package:lugat/data/services/study_group_service.dart';
import 'package:lugat/features/daily_challenge/presentation/widgets/alphabet_wheel_widget.dart';
import 'package:lugat/features/daily_challenge/state/daily_challenge_state.dart';
import 'package:lugat/features/dictionary/presentation/widgets/quick_review_sheet.dart';
import 'package:lugat/features/onboarding/presentation/widgets/onboarding_quick_play_step.dart';
import 'package:lugat/features/puzzle/presentation/widgets/word_meaning_sheet.dart';

class _EnabledFakeCloudSyncService extends NoopCloudSyncService {
  const _EnabledFakeCloudSyncService();

  @override
  bool get isEnabled => true;

  @override
  Map<String, String> buildAuthHeaders() => const {
        'X-Player-Id': 'ch_local_test',
        'X-Player-Token': 'test_token_1234',
      };
}

class _FakeDictionaryRepository implements DictionaryRepository {
  _FakeDictionaryRepository(this._entries);

  final List<DictionaryEntry> _entries;

  @override
  Future<void> ensureLoaded() async {}

  @override
  int get totalCount => _entries.length;

  @override
  DictionaryEntry? lookup(String normalizedKey) {
    for (final e in _entries) {
      if (e.key == normalizedKey) return e;
    }
    return null;
  }

  @override
  List<DictionaryEntry> search(String query, {int limit = 100}) =>
      _entries.take(limit).toList(growable: false);

  @override
  List<DictionaryEntry> getAll({int limit = 200}) =>
      _entries.take(limit).toList(growable: false);

  @override
  List<DictionaryEntry> findRelated(DictionaryEntry entry, {int limit = 4}) =>
      const [];

  @override
  List<DictionaryEntry> getRandomDistractors(String excludeKey, int count) =>
      _entries
          .where((e) => e.key != excludeKey)
          .take(count)
          .toList(growable: false);

  @override
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter) =>
      _entries
          .where((e) => e.display.startsWith(normalizedLetter))
          .toList(growable: false);
}

Widget _wrapWithTheme(Widget child) {
  return MaterialApp(
    theme: ThemeData(
      extensions: const [AppPalette.light],
    ),
    home: Scaffold(
      body: SingleChildScrollView(child: child),
    ),
  );
}

void main() {
  group('Phase 2 Backend Models & StudyGroupService', () {
    test('HttpStudyGroupService handles create, join, mine, and leave',
        () async {
      final recordedRequests = <String>[];
      final mockClient = MockClient((request) async {
        recordedRequests.add('${request.method} ${request.url.path}');
        if (request.url.path == '/v1/groups/create') {
          return http.Response(
            jsonEncode({
              'groupCode': 'NUR77K',
              'name': 'Barla Talebeleri',
            }),
            200,
          );
        }
        if (request.url.path == '/v1/groups/join') {
          return http.Response(
            jsonEncode({
              'groupCode': 'NUR77K',
              'name': 'Barla Talebeleri',
            }),
            200,
          );
        }
        if (request.url.path == '/v1/groups/mine') {
          return http.Response(
            jsonEncode({
              'groups': [
                {
                  'groupCode': 'NUR77K',
                  'name': 'Barla Talebeleri',
                  'memberCount': 2,
                  'maxMembers': 30,
                  'isOwner': true,
                  'entries': [
                    {
                      'playerId': 'ch_local_test',
                      'nickname': 'Kâtip',
                      'weeklyScore': 420,
                      'rank': 1,
                      'isCurrentPlayer': true,
                    },
                    {
                      'playerId': 'usr_abcd12',
                      'nickname': 'Said',
                      'weeklyScore': 310,
                      'rank': 2,
                      'isCurrentPlayer': false,
                    },
                  ],
                },
              ],
            }),
            200,
          );
        }
        if (request.url.path == '/v1/groups/leave') {
          return http.Response(jsonEncode({'ok': true}), 200);
        }
        return http.Response(jsonEncode({'error': 'not_found'}), 404);
      });

      final service = HttpStudyGroupService(
        httpClient: mockClient,
        cloudSyncService: const _EnabledFakeCloudSyncService(),
        cloudConfig: const CloudConfig(apiBaseUrl: 'https://example.test'),
      );

      final created = await service.createGroup('Barla Talebeleri');
      expect(created.ok, isTrue);
      expect(created.groupCode, 'NUR77K');

      final joined = await service.joinGroup('nur77k');
      expect(joined.ok, isTrue);
      expect(joined.groupName, 'Barla Talebeleri');

      final groups = await service.fetchMyGroups('2026-12-04');
      expect(groups, hasLength(1));
      expect(groups.first.memberCount, 2);
      expect(groups.first.isOwner, isTrue);
      expect(groups.first.entries.first.nickname, 'Kâtip');

      final left = await service.leaveGroup('NUR77K');
      expect(left.ok, isTrue);

      expect(recordedRequests, [
        'POST /v1/groups/create',
        'POST /v1/groups/join',
        'GET /v1/groups/mine',
        'POST /v1/groups/leave',
      ]);
    });

    test('WeeklyLeagueSummary.fromJson parses promoted and demoted lastWeekResult',
        () {
      final promoted = WeeklyLeagueSummary.fromJson({
        'weekKey': '2026-W49',
        'tier': 2,
        'tierName': 'Altın Divan',
        'totalMembers': 25,
        'promotionCount': 5,
        'demotionCount': 5,
        'entries': const [],
        'lastWeekResult': {
          'weekKey': '2026-W48',
          'outcome': 'promoted',
          'rank': 1,
          'tier': 2,
        },
      });
      expect(promoted.lastWeekResult, isNotNull);
      expect(promoted.lastWeekResult!.outcome, 'promoted');
      expect(promoted.lastWeekResult!.rank, 1);
      expect(promoted.lastWeekResult!.tier, 2);

      final demoted = WeeklyLeagueSummary.fromJson({
        'weekKey': '2026-W49',
        'tier': 1,
        'tierName': 'Gümüş Divan',
        'entries': const [],
        'lastWeekResult': {
          'weekKey': '2026-W48',
          'outcome': 'demoted',
          'rank': 24,
          'tier': 1,
        },
      });
      expect(demoted.lastWeekResult!.outcome, 'demoted');
      expect(demoted.lastWeekResult!.rank, 24);
    });
  });

  group('Phase 2 Dictionary, FTUE & Accessibility Widgets', () {
    testWidgets(
        'WordMeaningSheet renders corpus example quotes and triggers onSpeakWord',
        (tester) async {
      var speakCalls = 0;

      await tester.pumpWidget(
        _wrapWithTheme(
          WordMeaningSheet(
            wordDisplay: 'HİKMET',
            wordKey: 'HIKMET',
            clue: 'Faydalı gaye ve derin sır',
            meaning: 'Her şeyin bir gaye ve maslahata binaen yaratılması.',
            isSaved: false,
            masteryLevel: 2,
            exampleQuotes: const [
              (
                source: 'Sözler • Birinci Söz',
                sentence: 'Her şeyde bir hikmet ve maslahat görünür.',
              ),
            ],
            onSpeakWord: () => speakCalls++,
            onToggleSave: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('KÜLLİYATTA GEÇTİĞİ VECİZELER'), findsOneWidget);
      expect(
        find.text('Her şeyde bir hikmet ve maslahat görünür.'),
        findsOneWidget,
      );
      expect(find.text('Sözler • Birinci Söz'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.volume_up_rounded));
      await tester.pump();
      expect(speakCalls, 1);
    });

    testWidgets(
        'OnboardingQuickPlayStep completes two blanks and displays İlk Ölçüm badge',
        (tester) async {
      var completedCalls = 0;
      await tester.pumpWidget(
        _wrapWithTheme(
          OnboardingQuickPlayStep(
            onCompleted: () => completedCalls++,
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('ftue_opt_dusunur')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('ftue_opt_lezzet')));
      await tester.pumpAndSettle();

      expect(completedCalls, 1);
      expect(find.text('Harika! İlk vecizeni çözdün ✨'), findsOneWidget);
      expect(find.textContaining('İlk Ölçüm: %100'), findsOneWidget);
    });

    testWidgets(
        'AlphabetWheelWidget and QuickReviewSheet expose Semantics labels',
        (tester) async {
      final semanticsHandle = tester.ensureSemantics();
      const sampleEntries = [
        DictionaryEntry(
          key: 'ADALET',
          display: 'Adalet',
          clue: 'Hak ve hukuka uygunluk',
          meaning: 'Herkese hakkını verme, doğruluk.',
          tier: 1,
        ),
        DictionaryEntry(
          key: 'HIKMET',
          display: 'Hikmet',
          clue: 'Faydalı gaye ve derin sır',
          meaning: 'Gayeli ve manalı hakikat.',
          tier: 1,
        ),
        DictionaryEntry(
          key: 'MARIFET',
          display: 'Marifet',
          clue: 'Tanıma ve irfan',
          meaning: 'Derin ilim ve tanıma.',
          tier: 1,
        ),
        DictionaryEntry(
          key: 'TEFEKKUR',
          display: 'Tefekkür',
          clue: 'Derin düşünme',
          meaning: 'Kalp ve akılla ibretli düşünme.',
          tier: 1,
        ),
      ];

      final questions = List<DailyQuestionItem>.generate(
        kDailyChallengeLetters.length,
        (i) => DailyQuestionItem(
          index: i,
          letter: kDailyChallengeLetters[i],
          target: sampleEntries[i % sampleEntries.length],
          options: sampleEntries,
        ),
      );
      final challengeState = DailyChallengeState.initial(
        dateKey: '2026-12-04',
        questions: questions,
        maxSeconds: 90,
        alreadyCompletedToday: false,
      );

      await tester.pumpWidget(
        _wrapWithTheme(
          SizedBox(
            height: 360,
            child: AlphabetWheelWidget(state: challengeState),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel(RegExp('27 harfli bilgi çarkı')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('A harfi, active'), findsOneWidget);

      final progress = PlayerProgress.initial().copyWith(
        discoveredWords: {'ADALET', 'HIKMET', 'MARIFET'},
      );
      await tester.pumpWidget(
        _wrapWithTheme(
          QuickReviewSheet(
            progress: progress,
            dictionaryRepository: _FakeDictionaryRepository(sampleEntries),
            onAnswer: (_, _) {},
            onFinish: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel(RegExp('^(Adalet|Hikmet|Marifet|Tefekkür)\$')),
        findsAtLeastNWidgets(1),
      );

      semanticsHandle.dispose();
    });
  });
}
