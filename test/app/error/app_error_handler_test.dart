import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/app/error/app_error.dart';
import 'package:smart_runner/app/error/app_error_handler.dart';
import 'package:smart_runner/app/error/app_error_messages.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_ar.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_en.dart';

import '../../helpers/test_helpers.dart';

void main() {
  late RecordingLogger logger;
  late AppErrorHandler handler;

  setUp(() {
    logger = RecordingLogger();
    handler = AppErrorHandler(logger: logger, isProduction: true);
  });

  test('framework errors are logged', () {
    handler.handleFlutterError(
      FlutterErrorDetails(
        exception: StateError('x'),
        stack: StackTrace.current,
      ),
    );

    expect(logger.errors, hasLength(1));
  });

  test('async errors are logged and reported as handled', () {
    final handled = handler.handleAsyncError(
      StateError('x'),
      StackTrace.current,
    );

    expect(handled, isTrue);
    expect(logger.errors, hasLength(1));
  });

  test('install replaces the global handlers and uninstall restores them', () {
    final previousFlutterHandler = FlutterError.onError;
    final previousPlatformHandler = PlatformDispatcher.instance.onError;
    addTearDown(handler.uninstall);

    handler.install();
    handler.install(); // installing twice must not lose the original handlers
    expect(FlutterError.onError, isNot(same(previousFlutterHandler)));

    handler.uninstall();
    expect(FlutterError.onError, same(previousFlutterHandler));
    expect(PlatformDispatcher.instance.onError, same(previousPlatformHandler));
  });

  test('user messages depend on the error kind only, in both languages', () {
    final en = AppLocalizationsEn();
    final ar = AppLocalizationsAr();
    final startup = AppError(
      kind: AppErrorKind.startup,
      cause: StateError('national id 123'),
    );
    const unexpected = AppError(kind: AppErrorKind.unexpected);

    expect(startup.userMessage(en), en.errorStartup);
    expect(startup.userMessage(ar), ar.errorStartup);
    expect(unexpected.userMessage(en), en.errorUnexpected);
    expect(startup.userMessage(en), isNot(contains('123')));
  });
}
