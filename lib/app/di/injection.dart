import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_runner/app/config/app_config.dart';
import 'package:smart_runner/app/error/app_error_handler.dart';
import 'package:smart_runner/app/router/app_router.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/logging/app_logger.dart';
import 'package:smart_runner/core/logging/developer_logger.dart';
import 'package:smart_runner/features/excel_import/data/card_import_service.dart';
import 'package:smart_runner/features/excel_import/domain/repositories/card_import_repository.dart';
import 'package:smart_runner/features/excel_import/domain/use_cases/import_cards_snapshot.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_cubit.dart';

void configureDependencies(GetIt getIt, AppConfig config) {
  registerCoreDependencies(getIt, config);
  registerAppDependencies(getIt);
}

void registerCoreDependencies(GetIt getIt, AppConfig config) {
  getIt
    ..registerSingleton<AppConfig>(config)
    ..registerSingleton<AppLogger>(
      DeveloperLogger(isProduction: config.isProduction),
    )
    ..registerLazySingleton<AppDatabase>(
      AppDatabase.new,
      dispose: (database) => database.close(),
    );
}

void registerAppDependencies(GetIt getIt) {
  getIt
    ..registerSingleton<AppErrorHandler>(
      AppErrorHandler(
        logger: getIt<AppLogger>(),
        isProduction: getIt<AppConfig>().isProduction,
      ),
    )
    ..registerFactory<GoRouter>(createAppRouter)
    ..registerFactory<AppPreferencesCubit>(AppPreferencesCubit.new)
    // Concrete service stays registered for existing callers and tests.
    // New code must depend on CardImportRepository or ImportCardsSnapshot.
    ..registerLazySingleton<CardImportService>(
      () => CardImportService(database: getIt<AppDatabase>()),
    )
    ..registerLazySingleton<CardImportRepository>(
      () => getIt<CardImportService>(),
    )
    ..registerFactory<ImportCardsSnapshot>(
      () => ImportCardsSnapshot(getIt<CardImportRepository>()),
    );
}
