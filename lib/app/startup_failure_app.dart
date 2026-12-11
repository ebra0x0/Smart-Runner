import 'package:material_ui/material_ui.dart';
import 'package:smart_runner/app/error/app_error.dart';
import 'package:smart_runner/app/error/app_error_messages.dart';
import 'package:smart_runner/core/localization/generated/app_localizations.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/localization/locale_resolution.dart';
import 'package:smart_runner/core/theme/app_spacing.dart';
import 'package:smart_runner/core/theme/app_theme.dart';

/// Minimal app shown when startup fails. It needs no dependency injection, so
/// it still works when DI itself is what failed.
class StartupFailureApp extends StatelessWidget {
  const StartupFailureApp({required this.error, super.key});

  final AppError error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeResolutionCallback: resolveSupportedLocale,
      home: _StartupFailureView(error: error),
    );
  }
}

class _StartupFailureView extends StatelessWidget {
  const _StartupFailureView({required this.error});

  final AppError error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(
            error.userMessage(context.l10n),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ),
    );
  }
}
