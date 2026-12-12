import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/app/router/app_router.dart';
import 'package:smart_runner/app/router/route_names.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_ar.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_en.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_cubit.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_state.dart';
import 'package:smart_runner/features/settings/presentation/pages/settings_page.dart';
import 'package:drift/native.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/features/settings/data/drift_app_settings_repository.dart';
import 'package:smart_runner/core/settings/distributor_codes.dart';

import '../../helpers/test_helpers.dart';

void main() {
  final en = AppLocalizationsEn();
  final ar = AppLocalizationsAr();

  group('AppPreferencesCubit', () {
    test('generates the exact 66 fixed-length distributor codes', () {
      expect(distributorCodes, hasLength(66));
      expect(distributorCodes.first, 'X01');
      expect(distributorCodes[8], 'X09');
      expect(distributorCodes[9], 'X10');
      expect(distributorCodes.last, 'X66');
      expect(distributorCodes.every((code) => code.length == 3), isTrue);
    });

    test('rejects all invalid fixed-length distributor formats', () {
      for (final code in ['X1', 'X9', 'X001', 'x09', 'X00', 'X67']) {
        expect(isValidDistributorCode(code), isFalse, reason: code);
      }
    });

    test('starts on system language and system theme', () {
      final cubit = AppPreferencesCubit();
      addTearDown(cubit.close);

      expect(cubit.state.language, AppLanguage.system);
      expect(cubit.state.themeMode, ThemeMode.system);
      expect(cubit.state.language.locale, isNull);
    });

    test('emits only when something actually changes', () async {
      final cubit = AppPreferencesCubit();
      addTearDown(cubit.close);
      final emitted = <AppPreferencesState>[];
      final subscription = cubit.stream.listen(emitted.add);
      addTearDown(subscription.cancel);

      cubit.setThemeMode(ThemeMode.dark);
      cubit.setThemeMode(ThemeMode.dark); // unchanged: must not emit again
      cubit.setThemeMode(ThemeMode.light);
      await Future<void>.delayed(Duration.zero);

      expect(emitted.map((state) => state.themeMode), [
        ThemeMode.dark,
        ThemeMode.light,
      ]);
    });

    test('maps each language choice to its locale', () {
      expect(AppLanguage.arabic.locale, const Locale('ar'));
      expect(AppLanguage.english.locale, const Locale('en'));
    });

    test('restores and updates the persisted distributor code', () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final repository = DriftAppSettingsRepository(database: database);

      await repository.saveDistributorCode('X25');
      final restored = await DriftAppSettingsRepository(
        database: database,
      ).loadDistributorCode();
      expect(restored, 'X25');

      await repository.saveDistributorCode('X50');
      expect(await repository.loadDistributorCode(), 'X50');
    });

    test('rejects invalid distributor codes', () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final repository = DriftAppSettingsRepository(database: database);

      expect(repository.normalizeDistributorCode(' X25 '), 'X25');
      expect(repository.normalizeDistributorCode(''), isNull);
      expect(repository.normalizeDistributorCode('bad code'), isNull);
      expect(repository.normalizeDistributorCode('X1'), isNull);
      expect(repository.normalizeDistributorCode('X9'), isNull);
      expect(repository.normalizeDistributorCode('X001'), isNull);
      expect(repository.normalizeDistributorCode('x09'), isNull);
      expect(repository.normalizeDistributorCode('X00'), isNull);
      expect(repository.normalizeDistributorCode('X67'), isNull);
    });

    test(
      'old X9 storage remains unconfigured instead of being normalized',
      () async {
        final database = AppDatabase(NativeDatabase.memory());
        addTearDown(database.close);
        await database
            .into(database.appSettings)
            .insert(
              AppSettingsCompanion.insert(key: 'distributor_code', value: 'X9'),
            );
        final repository = DriftAppSettingsRepository(database: database);

        expect(await repository.loadDistributorCode(), isNull);
      },
    );
  });

  testWidgets('the settings page switches language and theme', (tester) async {
    final router = createAppRouter(initialLocation: RoutePaths.settings);
    await pumpApp(tester, createRouter: () => router);
    final settings = find.byType(SettingsPage);
    expect(Directionality.of(tester.element(settings)), TextDirection.ltr);
    expect(Theme.of(tester.element(settings)).brightness, Brightness.light);

    await tester.tap(find.text(en.languageArabic));
    await tester.pumpAndSettle();
    expect(Directionality.of(tester.element(settings)), TextDirection.rtl);
    expect(find.text(ar.settingsTheme), findsOneWidget);

    await tester.tap(find.text(ar.themeDark));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(settings)).brightness, Brightness.dark);
  });
}
