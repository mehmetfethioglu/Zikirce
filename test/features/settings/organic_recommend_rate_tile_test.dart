import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zikirce/core/localization/app_localizations.dart';
import 'package:zikirce/core/providers/tv_mode_provider.dart';
import 'package:zikirce/core/services/organic_recommend_milestone_service.dart';
import 'package:zikirce/features/hatim/presentation/widgets/hatim_duasi_dedication_and_completion.dart';
import 'package:zikirce/features/settings/presentation/widgets/organic_recommend_rate_tile.dart';

class _StubStoreLauncher implements StoreLinkLauncher {
  final List<Uri> launched = [];
  bool returnValue;

  _StubStoreLauncher({this.returnValue = true});

  @override
  Future<bool> launchExternal(Uri uri) async {
    launched.add(uri);
    return returnValue;
  }
}

class _StubShareLauncher implements ShareLauncher {
  final List<String> sharedTexts = [];

  @override
  Future<void> shareText(
    String text, {
    String? subject,
    BuildContext? context,
  }) async {
    sharedTexts.add(text);
  }
}

Widget _wrap({
  required Widget child,
  Locale locale = const Locale('tr'),
  TargetPlatform platform = TargetPlatform.android,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: ThemeData(platform: platform),
    home: Scaffold(body: child),
  );
}

void main() {
  tearDown(() {
    TvModeService.setHardwareTvForTest(false);
    TvModeService.setTvModeActiveForTest(false);
  });

  testWidgets('OrganicRecommendRateTile triggers share and store launch in TR',
      (tester) async {
    final store = _StubStoreLauncher();
    final share = _StubShareLauncher();
    final service = OrganicRecommendMilestoneService(
      storeLinkLauncher: store,
      shareLauncher: share,
    );

    await tester.pumpWidget(
      _wrap(
        child: OrganicRecommendRateTile(service: service),
        platform: TargetPlatform.android,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sevdiklerine Tavsiye Et'), findsOneWidget);
    expect(find.text('Mağazada Değerlendir'), findsOneWidget);

    await tester.tap(find.byKey(const Key('organic_recommend_share_tile')));
    await tester.pumpAndSettle();
    expect(share.sharedTexts.single, contains(OrganicRecommendMilestoneService.portalUrl));

    await tester.tap(find.byKey(const Key('organic_recommend_rate_tile')));
    await tester.pumpAndSettle();
    expect(
      store.launched.single.toString(),
      OrganicRecommendMilestoneService.googlePlayUrl,
    );
  });

  testWidgets('OrganicRecommendRateTile uses App Store URL on iOS and EN copy',
      (tester) async {
    final store = _StubStoreLauncher(returnValue: false);
    final service = OrganicRecommendMilestoneService(
      storeLinkLauncher: store,
      shareLauncher: _StubShareLauncher(),
    );

    await tester.pumpWidget(
      _wrap(
        locale: const Locale('en'),
        platform: TargetPlatform.iOS,
        child: OrganicRecommendRateTile(service: service),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recommend to Loved Ones'), findsOneWidget);
    await tester.tap(find.byKey(const Key('organic_recommend_rate_tile')));
    await tester.pumpAndSettle();
    expect(
      store.launched.single.toString(),
      OrganicRecommendMilestoneService.appStoreUrl,
    );
    expect(find.text('Could not open the store page.'), findsOneWidget);
  });

  testWidgets('OrganicRecommendRateTile stays hidden in TV Rahle mode',
      (tester) async {
    TvModeService.setTvModeActiveForTest(true);
    await tester.pumpWidget(_wrap(child: const OrganicRecommendRateTile()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('organic_recommend_share_tile')), findsNothing);
    expect(find.byKey(const Key('organic_recommend_rate_tile')), findsNothing);
  });

  testWidgets('HatimDuasiCompletionBanner shows voluntary button only on completion outside TV',
      (tester) async {
    final share = _StubShareLauncher();
    final service = OrganicRecommendMilestoneService(
      storeLinkLauncher: _StubStoreLauncher(),
      shareLauncher: share,
    );

    await tester.pumpWidget(
      _wrap(
        child: HatimDuasiCompletionBanner(
          hatimTitle: 'Test Hatim',
          isMukabele: false,
          isCompletionCelebration: false,
          recommendService: service,
        ),
      ),
    );
    expect(find.byKey(const Key('hatim_optional_recommend_btn')), findsNothing);

    await tester.pumpWidget(
      _wrap(
        child: HatimDuasiCompletionBanner(
          hatimTitle: 'Test Hatim',
          isMukabele: false,
          isCompletionCelebration: true,
          recommendService: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hatim_optional_recommend_btn')), findsOneWidget);
    await tester.tap(find.byKey(const Key('hatim_optional_recommend_btn')));
    await tester.pumpAndSettle();
    expect(share.sharedTexts.length, 1);

    TvModeService.setTvModeActiveForTest(true);
    await tester.pumpWidget(
      _wrap(
        child: HatimDuasiCompletionBanner(
          hatimTitle: 'Test Hatim',
          isMukabele: false,
          isCompletionCelebration: true,
          recommendService: service,
        ),
      ),
    );
    expect(find.byKey(const Key('hatim_optional_recommend_btn')), findsNothing);
  });
}
