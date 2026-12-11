import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_state.dart';

/// Presentation state for the language and theme choice.
///
/// Held in memory only. Persisting it needs local storage, which arrives with
/// the database task; until then the choice lasts for the app session.
class AppPreferencesCubit extends Cubit<AppPreferencesState> {
  AppPreferencesCubit() : super(const AppPreferencesState());

  void setLanguage(AppLanguage language) =>
      emit(state.copyWith(language: language));

  void setThemeMode(ThemeMode themeMode) =>
      emit(state.copyWith(themeMode: themeMode));
}
