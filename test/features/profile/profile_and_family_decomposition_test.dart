import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organicscore/core/theme/app_theme.dart';
import 'package:organicscore/features/family_profiles/domain/family_profile_engine.dart';
import 'package:organicscore/features/family_profiles/presentation/widgets/family_profile_card.dart';
import 'package:organicscore/features/family_profiles/presentation/widgets/family_profile_editor_sheet.dart';
import 'package:organicscore/features/profile/presentation/profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  });

  group('Profile & Family Profiles Decomposed UI Tests', () {
    testWidgets('ProfileScreen renders header, stats, nutrition card, badges & backup without overflow on 360x780', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ProfileScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Profil & Katkı Rozetleri'), findsOneWidget);
      expect(find.text('Katkı İstatistikleri'), findsOneWidget);
      expect(find.text('Puanlama & Sağlık Tercihlerim'), findsOneWidget);

      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Kazanılan Rozetler'),
        200,
        scrollable: scrollable,
      );
      expect(find.text('Kazanılan Rozetler'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Çevrimdışı JSON Yedekleme'),
        200,
        scrollable: scrollable,
      );
      expect(find.text('Çevrimdışı JSON Yedekleme'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('FamilyProfileCard and FamilyProfileEditorSheet render and submit cleanly on 360x780', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final sampleProfile = FamilyProfile(
        id: 1,
        profileName: 'Küçük Ege',
        isActive: true,
        restrictions: const ['GLUTEN', 'HIGH_SUGAR'],
      );

      String? savedName;
      List<String>? savedRestrictions;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Padding(
                padding: const EdgeInsets.all(16),
                child: FamilyProfileCard(
                  profile: sampleProfile,
                  canDelete: false,
                  onEdit: () => FamilyProfileEditorSheet.showEdit(
                    ctx,
                    profile: sampleProfile,
                    onSave: (name, restrictions) async {
                      savedName = name;
                      savedRestrictions = restrictions;
                    },
                  ),
                  onEditSensitivity: () {},
                  onSetActive: () {},
                  onDelete: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Küçük Ege'), findsOneWidget);
      expect(find.text('AKTİF'), findsOneWidget);

      await tester.tap(find.text('Küçük Ege'));
      await tester.pumpAndSettle();

      expect(find.text('Profili Düzenle'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Büyük Ege');
      await tester.tap(find.text('Değişiklikleri Kaydet'));
      await tester.pumpAndSettle();

      expect(savedName, 'Büyük Ege');
      expect(savedRestrictions, isNotNull);
      expect(tester.takeException(), isNull);
    });
  });
}
