import 'package:smart_runner/app/error/app_error.dart';
import 'package:smart_runner/core/localization/generated/app_localizations.dart';

extension AppErrorMessages on AppError {
  /// Localized, non-technical message for the user.
  String userMessage(AppLocalizations l10n) => switch (kind) {
    AppErrorKind.startup => l10n.errorStartup,
    AppErrorKind.unexpected => l10n.errorUnexpected,
  };
}
