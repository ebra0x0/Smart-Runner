import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_runner/app/config/app_config.dart';
import 'package:smart_runner/app/error/app_error_handler.dart';
import 'package:smart_runner/app/router/app_router.dart';
import 'package:smart_runner/core/logging/app_logger.dart';
import 'package:smart_runner/core/logging/developer_logger.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_cubit.dart';

/// Registers everything the foundation needs on [getIt].
///
/// The container is passed in (no global instance is touched), so each app run
/// and each test owns its own container. Calling this twice on the same
/// container fails fast because GetIt rejects duplicate registrations.
void configureDependencies(GetIt getIt, AppConfig config) {
  registerCoreDependencies(getIt, config);
  registerAppDependencies(getIt);
}

/// Infrastructure shared by everything: configuration and logging.
void registerCoreDependencies(GetIt getIt, AppConfig config) {
  getIt
    ..registerSingleton<AppConfig>(config)
    ..registerSingleton<AppLogger>(
      DeveloperLogger(isProduction: config.isProduction),
    );
}

/// App-level pieces. Needs [AppConfig] and [AppLogger] to be registered first;
/// tests can register fakes for those and then call this function.
///
/// Registration strategy:
/// - singleton: stateless or process-wide objects (config, logger, error handler);
/// - factory: objects with a lifecycle that the app root owns and disposes
///   (router, preferences cubit).
/// Future features add their own `register<Feature>Dependencies` function and
/// call it from [configureDependencies].
void registerAppDependencies(GetIt getIt) {
  getIt
    ..registerSingleton<AppErrorHandler>(
      AppErrorHandler(
        logger: getIt<AppLogger>(),
        isProduction: getIt<AppConfig>().isProduction,
      ),
    )
    ..registerFactory<GoRouter>(createAppRouter)
    ..registerFactory<AppPreferencesCubit>(AppPreferencesCubit.new);
}
