// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Distributor Assistant';

  @override
  String get navToday => 'Today';

  @override
  String get navCards => 'Cards';

  @override
  String get navFollowUps => 'Follow-ups';

  @override
  String get titleRoute => 'Route';

  @override
  String get titleClosing => 'Closing';

  @override
  String get titleExcelImport => 'Excel import';

  @override
  String get titleSettings => 'Settings';

  @override
  String get menuMore => 'More';

  @override
  String get placeholderBadge => 'Placeholder';

  @override
  String get placeholderDescription =>
      'This section is not built yet. It will be implemented in a later task.';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get optionSystem => 'System';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsNote =>
      'These choices apply until the app is closed. Saving them will be added together with the local database.';

  @override
  String get notFoundTitle => 'Page not found';

  @override
  String get notFoundAction => 'Back to Today';

  @override
  String get errorStartup =>
      'The app could not start. Please close it and open it again.';

  @override
  String get errorUnexpected => 'Something went wrong. Please try again.';
}
