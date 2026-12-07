import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:smart_runner/app/bootstrap.dart';
import 'package:smart_runner/app/startup_failure_app.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_en.dart';
import 'package:smart_runner/features/today/presentation/pages/today_page.dart';

import '../helpers/test_helpers.dart';

void main() {
  final en = AppLocalizationsEn();

  testWidgets('starts on the Today tab', (tester) async {
    await tester.pumpWidget(
      buildRootWidget(
        config: testConfig,
        container: GetIt.asNewInstance(),
        installErrorHandlers: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TodayPage), findsOneWidget);
    expect(appBarTitle(en.navToday), findsOneWidget);
  });

  testWidgets('shows a localized failure screen when startup throws', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildRootWidget(
        config: testConfig,
        container: GetIt.asNewInstance(),
        configure: (container, config) => throw StateError('boom 1234567890'),
        installErrorHandlers: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StartupFailureApp), findsOneWidget);
    expect(find.text(en.errorStartup), findsOneWidget);
    // Technical details must never reach the user.
    expect(find.textContaining('boom'), findsNothing);
    expect(find.textContaining('1234567890'), findsNothing);
  });
}
