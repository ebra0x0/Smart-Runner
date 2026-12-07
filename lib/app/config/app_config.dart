import 'package:flutter/foundation.dart';

enum AppEnvironment { development, production }

/// Build-level configuration. Deliberately tiny: it only carries what the
/// foundation needs (logging and error presentation depend on it).
class AppConfig {
  const AppConfig({required this.environment});

  factory AppConfig.fromBuildMode() => const AppConfig(
        environment: kReleaseMode
            ? AppEnvironment.production
            : AppEnvironment.development,
      );

  final AppEnvironment environment;

  bool get isProduction => environment == AppEnvironment.production;
}
