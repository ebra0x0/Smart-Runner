import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_state.dart';
import 'package:smart_runner/features/settings/domain/repositories/app_settings_repository.dart';
import 'package:smart_runner/core/settings/distributor_codes.dart';

/// Presentation state for the language and theme choice.
///
/// Held in memory only. Persisting it needs local storage, which arrives with
/// the database task; until then the choice lasts for the app session.
class AppPreferencesCubit extends Cubit<AppPreferencesState> {
  AppPreferencesCubit({AppSettingsRepository? settingsRepository})
    : _settingsRepository = settingsRepository,
      super(const AppPreferencesState(distributorCodeLoading: true)) {
    _load();
  }

  final AppSettingsRepository? _settingsRepository;

  Future<void> _load() async {
    if (_settingsRepository == null) {
      emit(state.copyWith(distributorCodeLoading: false));
      return;
    }
    final code = await _settingsRepository.loadDistributorCode();
    if (isClosed) return;
    emit(state.copyWith(distributorCode: code, distributorCodeLoading: false));
  }

  void setLanguage(AppLanguage language) =>
      emit(state.copyWith(language: language));

  void setThemeMode(ThemeMode themeMode) =>
      emit(state.copyWith(themeMode: themeMode));

  Future<String?> setDistributorCode(String code) async {
    final normalized = _settingsRepository?.normalizeDistributorCode(code);
    if (_settingsRepository == null) {
      final normalizedCode = code.trim();
      if (!isValidDistributorCode(normalizedCode)) return null;
      if (isClosed) return normalizedCode;
      emit(state.copyWith(distributorCode: normalizedCode));
      return normalizedCode;
    }
    if (normalized == null) return null;
    await _settingsRepository.saveDistributorCode(normalized);
    if (isClosed) return normalized;
    emit(state.copyWith(distributorCode: normalized));
    return normalized;
  }
}
