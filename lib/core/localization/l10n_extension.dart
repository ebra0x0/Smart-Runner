import 'package:flutter/widgets.dart';
import 'package:smart_runner/core/localization/generated/app_localizations.dart';

extension AppLocalizationsContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}
