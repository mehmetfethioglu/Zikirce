import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/services/organic_recommend_milestone_service.dart';

class _FakeStoreLauncher implements StoreLinkLauncher {
  Uri? lastUri;
  bool shouldSucceed;

  _FakeStoreLauncher({this.shouldSucceed = true});

  @override
  Future<bool> launchExternal(Uri uri) async {
    lastUri = uri;
    return shouldSucceed;
  }
}

class _FakeShareLauncher implements ShareLauncher {
  String? lastText;
  String? lastSubject;
  bool shouldThrow;

  _FakeShareLauncher({this.shouldThrow = false});

  @override
  Future<void> shareText(
    String text, {
    String? subject,
    BuildContext? context,
  }) async {
    if (shouldThrow) throw StateError('share failed');
    lastText = text;
    lastSubject = subject;
  }
}

void main() {
  final fixedNow = DateTime(2026, 12, 30, 12, 0);

  OrganicRecommendMilestoneService buildService({
    _FakeStoreLauncher? store,
    _FakeShareLauncher? share,
  }) {
    return OrganicRecommendMilestoneService(
      storeLinkLauncher: store ?? _FakeStoreLauncher(),
      shareLauncher: share ?? _FakeShareLauncher(),
      clock: () => fixedNow,
    );
  }

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('OrganicRecommendMilestoneService.canPrompt', () {
    test('blocks unconditionally during worship flow', () {
      final svc = buildService();
      expect(
        svc.canPrompt(
          inWorshipFlow: true,
          isTvMode: false,
          completedMilestones: 5,
          firstLaunchAt: fixedNow.subtract(const Duration(days: 60)),
          yearlyPromptCount: 0,
          lastPromptedAt: null,
        ),
        isFalse,
      );
    });

    test('blocks unconditionally in TV Rahle mode', () {
      final svc = buildService();
      expect(
        svc.canPrompt(
          inWorshipFlow: false,
          isTvMode: true,
          completedMilestones: 5,
          firstLaunchAt: fixedNow.subtract(const Duration(days: 60)),
          yearlyPromptCount: 0,
          lastPromptedAt: null,
        ),
        isFalse,
      );
    });

    test('requires milestone >= 1 or tenure >= 7 days', () {
      final svc = buildService();
      expect(
        svc.canPrompt(
          inWorshipFlow: false,
          isTvMode: false,
          completedMilestones: 0,
          firstLaunchAt: fixedNow.subtract(const Duration(days: 6)),
          yearlyPromptCount: 0,
          lastPromptedAt: null,
        ),
        isFalse,
      );
      expect(
        svc.canPrompt(
          inWorshipFlow: false,
          isTvMode: false,
          completedMilestones: 1,
          firstLaunchAt: fixedNow,
          yearlyPromptCount: 0,
          lastPromptedAt: null,
        ),
        isTrue,
      );
      expect(
        svc.canPrompt(
          inWorshipFlow: false,
          isTvMode: false,
          completedMilestones: 0,
          firstLaunchAt: fixedNow.subtract(const Duration(days: 7)),
          yearlyPromptCount: 0,
          lastPromptedAt: null,
        ),
        isTrue,
      );
    });

    test('enforces 120-day cooldown and yearly cap of 2', () {
      final svc = buildService();
      expect(
        svc.canPrompt(
          inWorshipFlow: false,
          isTvMode: false,
          completedMilestones: 2,
          firstLaunchAt: fixedNow.subtract(const Duration(days: 200)),
          yearlyPromptCount: 1,
          lastPromptedAt: fixedNow.subtract(const Duration(days: 119)),
        ),
        isFalse,
      );
      expect(
        svc.canPrompt(
          inWorshipFlow: false,
          isTvMode: false,
          completedMilestones: 2,
          firstLaunchAt: fixedNow.subtract(const Duration(days: 200)),
          yearlyPromptCount: 1,
          lastPromptedAt: fixedNow.subtract(const Duration(days: 120)),
        ),
        isTrue,
      );
      expect(
        svc.canPrompt(
          inWorshipFlow: false,
          isTvMode: false,
          completedMilestones: 2,
          firstLaunchAt: fixedNow.subtract(const Duration(days: 200)),
          yearlyPromptCount: 2,
          lastPromptedAt: fixedNow.subtract(const Duration(days: 150)),
        ),
        isFalse,
      );
    });

    test('persists prompt count and resets on new year', () async {
      var clockTime = DateTime(2026, 1, 10);
      final svc = OrganicRecommendMilestoneService(
        storeLinkLauncher: _FakeStoreLauncher(),
        shareLauncher: _FakeShareLauncher(),
        clock: () => clockTime,
      );
      final prefs = await SharedPreferences.getInstance();
      await svc.recordFirstLaunchIfUnset(prefsOverride: prefs);
      await svc.recordPromptShown(prefsOverride: prefs);

      clockTime = DateTime(2026, 6, 1);
      await svc.recordPromptShown(prefsOverride: prefs);
      expect(
        await svc.canPromptFromPrefs(
          inWorshipFlow: false,
          isTvMode: false,
          completedMilestonesOverride: 3,
          prefsOverride: prefs,
        ),
        isFalse,
      );

      clockTime = DateTime(2027, 1, 5);
      expect(
        await svc.canPromptFromPrefs(
          inWorshipFlow: false,
          isTvMode: false,
          completedMilestonesOverride: 3,
          prefsOverride: prefs,
        ),
        isTrue,
      );
    });
  });

  group('OrganicRecommendMilestoneService launchers', () {
    test('shares portal URL with calm TR/EN wording', () async {
      final share = _FakeShareLauncher();
      final svc = buildService(share: share);
      await svc.launchRecommendShare(isTurkish: true);
      expect(share.lastText, contains(OrganicRecommendMilestoneService.portalUrl));
      expect(share.lastText, contains('Reklamsız'));

      await svc.launchRecommendShare(isTurkish: false);
      expect(share.lastText, contains('ad-free'));
    });

    test('swallows share exception cleanly', () async {
      final svc = buildService(share: _FakeShareLauncher(shouldThrow: true));
      await expectLater(
        svc.launchRecommendShare(isTurkish: true),
        completes,
      );
    });

    test('opens verified store review URLs per platform', () async {
      final store = _FakeStoreLauncher();
      final svc = buildService(store: store);

      expect(await svc.openStoreReviewPage(TargetPlatform.android), isTrue);
      expect(store.lastUri.toString(), OrganicRecommendMilestoneService.googlePlayUrl);

      expect(await svc.openStoreReviewPage(TargetPlatform.iOS), isTrue);
      expect(store.lastUri.toString(), OrganicRecommendMilestoneService.appStoreUrl);

      final failSvc = buildService(store: _FakeStoreLauncher(shouldSucceed: false));
      expect(await failSvc.openStoreReviewPage(TargetPlatform.android), isFalse);
    });
  });
}
