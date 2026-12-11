import 'package:material_ui/material_ui.dart';

/// Typography overrides. Only weights are set here: Flutter already selects
/// script-appropriate line heights for Arabic, and fixing `height` or
/// `letterSpacing` would fight that (letter spacing can also break Arabic
/// letter joining). No font is bundled yet; the system font is used.
abstract final class AppTextStyles {
  static const TextTheme textTheme = TextTheme(
    headlineSmall: TextStyle(fontWeight: FontWeight.w600),
    titleLarge: TextStyle(fontWeight: FontWeight.w600),
    titleMedium: TextStyle(fontWeight: FontWeight.w600),
  );
}
