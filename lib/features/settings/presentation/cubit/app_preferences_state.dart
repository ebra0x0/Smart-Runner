import 'package:flutter/material.dart';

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
  });

  final AppLanguage language;
  final ThemeMode themeMode;

  AppPreferencesState copyWith({AppLanguage? language, ThemeMode? themeMode}) {
    return AppPreferencesState(
      language: language ?? this.language,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppPreferencesState &&
          other.language == language &&
          other.themeMode == themeMode;

  @override
  int get hashCode => Object.hash(language, themeMode);
}
