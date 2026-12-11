import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// Application title.
  ///
  /// In en, this message translates to:
  /// **'Distributor Assistant'**
  String get appTitle;

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @navCards.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get navCards;

  /// No description provided for @navFollowUps.
  ///
  /// In en, this message translates to:
  /// **'Follow-ups'**
  String get navFollowUps;

  /// No description provided for @titleRoute.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get titleRoute;

  /// No description provided for @titleClosing.
  ///
  /// In en, this message translates to:
  /// **'Closing'**
  String get titleClosing;

  /// No description provided for @titleExcelImport.
  ///
  /// In en, this message translates to:
  /// **'Excel import'**
  String get titleExcelImport;

  /// No description provided for @titleSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get titleSettings;

  /// No description provided for @menuMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get menuMore;

  /// No description provided for @placeholderBadge.
  ///
  /// In en, this message translates to:
  /// **'Placeholder'**
  String get placeholderBadge;

  /// No description provided for @placeholderDescription.
  ///
  /// In en, this message translates to:
  /// **'This section is not built yet. It will be implemented in a later task.'**
  String get placeholderDescription;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @optionSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get optionSystem;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @settingsNote.
  ///
  /// In en, this message translates to:
  /// **'These choices apply until the app is closed. Saving them will be added together with the local database.'**
  String get settingsNote;

  /// No description provided for @notFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get notFoundTitle;

  /// No description provided for @notFoundAction.
  ///
  /// In en, this message translates to:
  /// **'Back to Today'**
  String get notFoundAction;

  /// No description provided for @errorStartup.
  ///
  /// In en, this message translates to:
  /// **'The app could not start. Please close it and open it again.'**
  String get errorStartup;

  /// No description provided for @errorUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorUnexpected;

  /// No description provided for @importSelectFile.
  ///
  /// In en, this message translates to:
  /// **'Select Excel file'**
  String get importSelectFile;

  /// No description provided for @importFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get importFile;

  /// No description provided for @importSheet.
  ///
  /// In en, this message translates to:
  /// **'Sheet'**
  String get importSheet;

  /// No description provided for @importCurrentRunner.
  ///
  /// In en, this message translates to:
  /// **'Current runner'**
  String get importCurrentRunner;

  /// No description provided for @importNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get importNotConfigured;

  /// No description provided for @importConfirmRunner.
  ///
  /// In en, this message translates to:
  /// **'Confirm runner'**
  String get importConfirmRunner;

  /// No description provided for @importTotalRows.
  ///
  /// In en, this message translates to:
  /// **'Total source rows'**
  String get importTotalRows;

  /// No description provided for @importIncludedRows.
  ///
  /// In en, this message translates to:
  /// **'Included rows'**
  String get importIncludedRows;

  /// No description provided for @importExcludedRows.
  ///
  /// In en, this message translates to:
  /// **'Excluded rows'**
  String get importExcludedRows;

  /// No description provided for @importValidRows.
  ///
  /// In en, this message translates to:
  /// **'Valid rows'**
  String get importValidRows;

  /// No description provided for @importInvalidRows.
  ///
  /// In en, this message translates to:
  /// **'Invalid rows'**
  String get importInvalidRows;

  /// No description provided for @importDuplicateRows.
  ///
  /// In en, this message translates to:
  /// **'Duplicate records'**
  String get importDuplicateRows;

  /// No description provided for @importDistinctRunners.
  ///
  /// In en, this message translates to:
  /// **'Distinct runner codes'**
  String get importDistinctRunners;

  /// No description provided for @importHeaderMapping.
  ///
  /// In en, this message translates to:
  /// **'Header mapping'**
  String get importHeaderMapping;

  /// No description provided for @importUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get importUnknown;

  /// No description provided for @importConfirmInvalidRows.
  ///
  /// In en, this message translates to:
  /// **'Exclude invalid rows and continue'**
  String get importConfirmInvalidRows;

  /// No description provided for @importCommit.
  ///
  /// In en, this message translates to:
  /// **'Import snapshot'**
  String get importCommit;

  /// No description provided for @importing.
  ///
  /// In en, this message translates to:
  /// **'Importing...'**
  String get importing;

  /// No description provided for @importSuccess.
  ///
  /// In en, this message translates to:
  /// **'Import completed'**
  String get importSuccess;

  /// No description provided for @importNewCards.
  ///
  /// In en, this message translates to:
  /// **'New cards'**
  String get importNewCards;

  /// No description provided for @importUpdatedCards.
  ///
  /// In en, this message translates to:
  /// **'Updated cards'**
  String get importUpdatedCards;

  /// No description provided for @importUnchangedCards.
  ///
  /// In en, this message translates to:
  /// **'Unchanged cards'**
  String get importUnchangedCards;

  /// No description provided for @importMissingCards.
  ///
  /// In en, this message translates to:
  /// **'Missing from this snapshot'**
  String get importMissingCards;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
