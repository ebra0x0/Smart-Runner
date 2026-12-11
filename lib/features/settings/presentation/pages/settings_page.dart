import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/theme/app_spacing.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_cubit.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_state.dart';

/// Foundation-level settings: language and theme only. Business settings
/// (message texts, periods, retention reminder, holidays) belong to later tasks.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.titleSettings)),
      body: Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              _SectionLabel(l10n.settingsLanguage),
              const _LanguageSelector(),
              const SizedBox(height: AppSpacing.lg),
              _SectionLabel(l10n.settingsTheme),
              const _ThemeSelector(),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.settingsNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

class _LanguageSelector extends StatelessWidget {
  const _LanguageSelector();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<AppPreferencesCubit, AppPreferencesState>(
      buildWhen: (previous, current) => previous.language != current.language,
      builder: (context, state) {
        return SegmentedButton<AppLanguage>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: AppLanguage.system,
              label: Text(l10n.optionSystem),
            ),
            ButtonSegment(
              value: AppLanguage.arabic,
              label: Text(l10n.languageArabic),
            ),
            ButtonSegment(
              value: AppLanguage.english,
              label: Text(l10n.languageEnglish),
            ),
          ],
          selected: {state.language},
          onSelectionChanged: (selection) =>
              context.read<AppPreferencesCubit>().setLanguage(selection.first),
        );
      },
    );
  }
}

class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<AppPreferencesCubit, AppPreferencesState>(
      buildWhen: (previous, current) => previous.themeMode != current.themeMode,
      builder: (context, state) {
        return SegmentedButton<ThemeMode>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: ThemeMode.system,
              label: Text(l10n.optionSystem),
            ),
            ButtonSegment(value: ThemeMode.light, label: Text(l10n.themeLight)),
            ButtonSegment(value: ThemeMode.dark, label: Text(l10n.themeDark)),
          ],
          selected: {state.themeMode},
          onSelectionChanged: (selection) =>
              context.read<AppPreferencesCubit>().setThemeMode(selection.first),
        );
      },
    );
  }
}
