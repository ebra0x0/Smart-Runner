import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/theme/app_spacing.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_cubit.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_state.dart';
import 'package:smart_runner/core/settings/distributor_codes.dart';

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
              _SectionLabel(l10n.settingsDistributor),
              const _DistributorCodeSection(),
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

class _DistributorCodeSection extends StatefulWidget {
  const _DistributorCodeSection();

  @override
  State<_DistributorCodeSection> createState() =>
      _DistributorCodeSectionState();
}

class _DistributorCodeSectionState extends State<_DistributorCodeSection> {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<AppPreferencesCubit, AppPreferencesState>(
      buildWhen: (previous, current) =>
          previous.distributorCode != current.distributorCode ||
          previous.distributorCodeLoading != current.distributorCodeLoading,
      builder: (context, state) {
        if (state.distributorCodeLoading) {
          return const LinearProgressIndicator();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              state.distributorCode == null
                  ? l10n.distributorNotConfigured
                  : '${l10n.distributorCode}: ${state.distributorCode}',
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: distributorCodes.contains(state.distributorCode)
                  ? state.distributorCode
                  : null,
              isExpanded: true,
              items: distributorCodes
                  .map(
                    (code) => DropdownMenuItem(value: code, child: Text(code)),
                  )
                  .toList(growable: false),
              decoration: InputDecoration(
                labelText: l10n.distributorCode,
                hintText: l10n.distributorCodeHint,
              ),
              onChanged: (code) async {
                if (code == null) return;
                final saved = await context
                    .read<AppPreferencesCubit>()
                    .setDistributorCode(code);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      saved == null
                          ? l10n.distributorCodeInvalid
                          : l10n.distributorCodeSaved,
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
