import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_runner/app/app.dart';
import 'package:smart_runner/app/config/app_config.dart';
import 'package:smart_runner/app/router/app_router.dart';
import 'package:smart_runner/core/logging/app_logger.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_cubit.dart';

import 'fake_cards_repository.dart';

const testConfig = AppConfig(environment: AppEnvironment.development);

class LogEntry {
  const LogEntry(this.level, this.message, this.error);

  final LogLevel level;
  final String message;
  final Object? error;
}

/// In-memory logger for tests.
class RecordingLogger implements AppLogger {
  final List<LogEntry> entries = [];

  Iterable<LogEntry> get errors =>
      entries.where((entry) => entry.level == LogLevel.error);

  @override
  void debug(String message) =>
      entries.add(LogEntry(LogLevel.debug, message, null));

  @override
  void info(String message) =>
      entries.add(LogEntry(LogLevel.info, message, null));

  @override
  void warning(String message, {Object? error, StackTrace? stackTrace}) =>
      entries.add(LogEntry(LogLevel.warning, message, error));

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) =>
      entries.add(LogEntry(LogLevel.error, message, error));
}

/// Finds [text] inside the app bar only (tab labels repeat the same words).
Finder appBarTitle(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

/// 400x800 logical pixels: forces the bottom-bar layout.
void useNarrowScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// 1000x800 logical pixels: forces the navigation-rail layout.
void useWideScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1000, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> pumpApp(
  WidgetTester tester, {
  AppPreferencesCubit? preferences,
  GoRouter Function()? createRouter,
  CardsRepository? cardsRepository,
}) async {
  final cubit = preferences ?? AppPreferencesCubit();
  final repository = cardsRepository ?? FakeCardsRepository();
  await tester.pumpWidget(
    App(
      createRouter: createRouter ?? createAppRouter,
      createPreferences: () => cubit,
      createCardsRepository: () => repository,
    ),
  );
  await tester.pumpAndSettle();
}
