import 'package:material_ui/material_ui.dart';

/// Language choice. `system` follows the device language (falling back to
/// Arabic when the device language is not supported).
enum AppLanguage {
  system,
  arabic,
  english;

  /// `null` means "let the app resolve it from the device".
  Locale? get locale => switch (this) {
    AppLanguage.system => null,
    AppLanguage.arabic => const Locale('ar'),
    AppLanguage.english => const Locale('en'),
  };
}

class AppPreferencesState {
  const AppPreferencesState({
    this.language = AppLanguage.system,
    this.themeMode = ThemeMode.system,
    this.distributorCode,
    this.distributorCodeLoading = false,
  });

  final AppLanguage language;
  final ThemeMode themeMode;
  final String? distributorCode;
  final bool distributorCodeLoading;

  AppPreferencesState copyWith({
    AppLanguage? language,
    ThemeMode? themeMode,
    String? distributorCode,
    bool? distributorCodeLoading,
  }) {
    return AppPreferencesState(
      language: language ?? this.language,
      themeMode: themeMode ?? this.themeMode,
      distributorCode: distributorCode ?? this.distributorCode,
      distributorCodeLoading:
          distributorCodeLoading ?? this.distributorCodeLoading,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppPreferencesState &&
          other.language == language &&
          other.themeMode == themeMode &&
          other.distributorCode == distributorCode &&
          other.distributorCodeLoading == distributorCodeLoading;

  @override
  int get hashCode =>
      Object.hash(language, themeMode, distributorCode, distributorCodeLoading);
}
