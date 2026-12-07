import 'dart:ui';

/// Arabic is the primary language of the app, so it is also the fallback when
/// the device language is not supported.
const Locale fallbackLocale = Locale('ar');

/// Picks the supported locale that matches the device language, otherwise
/// [fallbackLocale]. Country codes are ignored on purpose (`ar_EG` -> `ar`).
Locale resolveSupportedLocale(
  Locale? deviceLocale,
  Iterable<Locale> supportedLocales,
) {
  if (deviceLocale != null) {
    for (final supported in supportedLocales) {
      if (supported.languageCode == deviceLocale.languageCode) {
        return supported;
      }
    }
  }
  return fallbackLocale;
}
