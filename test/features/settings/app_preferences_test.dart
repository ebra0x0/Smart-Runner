import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/app/router/app_router.dart';
import 'package:smart_runner/app/router/route_names.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_ar.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_en.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_cubit.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_state.dart';
import 'package:smart_runner/features/settings/presentation/pages/settings_page.dart';

import '../../helpers/test_helpers.dart';

void main() {
  final en = AppLocalizationsEn();
  final ar = AppLocalizationsAr();

  group('AppPreferencesCubit', () {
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
