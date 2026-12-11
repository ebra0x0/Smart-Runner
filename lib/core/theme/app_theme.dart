import 'package:material_ui/material_ui.dart';
import 'package:smart_runner/core/theme/app_colors.dart';
import 'package:smart_runner/core/theme/app_text_styles.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: AppTextStyles.textTheme,
      appBarTheme: const AppBarTheme(centerTitle: false),
    );
  }
}
