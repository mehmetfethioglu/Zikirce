import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/database/database_helper.dart';
import 'core/network/kilerce_entitlement_gateway.dart';
import 'core/theme/app_theme.dart';
import 'features/kiler/data/kilerce_household_sync_client.dart';
import 'features/kiler/domain/household_sync_gateway.dart';
import 'features/kiler/domain/household_sync_service.dart';
import 'features/kiler/domain/kiler_service.dart';
import 'features/kiler/domain/waste_savings_service.dart';
import 'features/kiler/presentation/kilerce_hub_screen.dart';
import 'features/monetization/domain/subscription_service.dart';
import 'core/services/locale_controller.dart';
import 'features/profile/domain/google_auth_sync_service.dart';
import 'features/profile/domain/user_profile_service.dart';
import 'features/recipes/data/kilerce_cloud_recipe_client.dart';
import 'features/recipes/data/kilerce_recipe_catalog.dart';
import 'features/recipes/domain/recipe_recommendation_engine.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  RecipeRecommendationEngine.registerCatalog(kilerceMasterRecipes);
  KilerceEntitlementGatewayBridge.register(KilerceCloudRecipeClient.instance);
  HouseholdSyncGatewayBridge.register(KilerceHouseholdSyncClient.instance);

  // Set system bar transparent styling
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  // Load saved theme & language preference, initialize SQLite database, Kilerce engine & user profile
  await ThemeController.instance.loadSavedTheme();
  await LocaleController.instance.loadSavedLocale();
  await DatabaseHelper().database;
  await Future.wait([
    KilerService.instance.loadAll(),
    HouseholdSyncService.instance.loadSavedHousehold(),
    UserProfileService.instance.loadProfile(),
    WasteSavingsService.instance.loadCurrentMonth(),
  ]);
  unawaited(GoogleAuthSyncService.instance.init());
  unawaited(SubscriptionService.instance.initAdMob());
  unawaited(SubscriptionService.instance.initRevenueCat());

  runApp(const ProviderScope(child: OrganicScoreApp()));
}

class OrganicScoreApp extends StatelessWidget {
  const OrganicScoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ThemeController.instance,
        LocaleController.instance,
      ]),
      builder: (context, child) {
        return MaterialApp(
          locale: LocaleController.instance.value,
          onGenerateTitle: (ctx) =>
              AppLocalizations.of(ctx)?.appTitle ??
              'Kilerce: Barkod, Dolap & Tarif',
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.amoledDarkTheme,
          themeMode: ThemeController.instance.value,
          home: const KilerceHubScreen(),
        );
      },
    );
  }
}
