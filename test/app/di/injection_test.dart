import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_runner/app/config/app_config.dart';
import 'package:smart_runner/app/di/injection.dart';
import 'package:smart_runner/app/error/app_error_handler.dart';
import 'package:smart_runner/core/logging/app_logger.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/features/excel_import/data/card_import_service.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_cubit.dart';

import '../../helpers/test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late GetIt getIt;

  setUp(() {
    getIt = GetIt.asNewInstance();
    getIt.registerSingleton<AppDatabase>(AppDatabase(NativeDatabase.memory()));
  });
  tearDown(() async {
    await getIt<AppDatabase>().close();
    await getIt.reset();
  });

  test('registers the foundation dependencies', () {
    configureDependencies(getIt, testConfig);

    expect(getIt<AppConfig>(), same(testConfig));
    expect(getIt.isRegistered<AppLogger>(), isTrue);
    expect(getIt.isRegistered<CardImportService>(), isTrue);
    expect(getIt<AppErrorHandler>(), same(getIt<AppErrorHandler>()));
  });

  test('router and preferences cubit are factories owned by the caller', () {
    configureDependencies(getIt, testConfig);

    final firstRouter = getIt<GoRouter>();
    final secondRouter = getIt<GoRouter>();
    addTearDown(firstRouter.dispose);
    addTearDown(secondRouter.dispose);
    expect(firstRouter, isNot(same(secondRouter)));

    final firstCubit = getIt<AppPreferencesCubit>();
    final secondCubit = getIt<AppPreferencesCubit>();
    addTearDown(firstCubit.close);
    addTearDown(secondCubit.close);
    expect(firstCubit, isNot(same(secondCubit)));
  });

  test('a fake logger can replace the real one before app registration', () {
    final logger = RecordingLogger();
    getIt
      ..registerSingleton<AppConfig>(testConfig)
      ..registerSingleton<AppLogger>(logger);
    registerAppDependencies(getIt);

    getIt<AppErrorHandler>().handleAsyncError(
      StateError('x'),
      StackTrace.current,
    );

    expect(logger.errors, hasLength(1));
  });

  test('registering twice on the same container fails fast', () {
    configureDependencies(getIt, testConfig);

    expect(
      () => configureDependencies(getIt, testConfig),
      throwsA(isA<Object>()),
    );
  });
}
