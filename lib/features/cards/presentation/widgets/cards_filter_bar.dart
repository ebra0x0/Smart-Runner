import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/theme/app_spacing.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';
import 'package:smart_runner/features/cards/presentation/cubit/cards_cubit.dart';
import 'package:smart_runner/features/cards/presentation/cubit/cards_state.dart';

class CardsFilterBar extends StatelessWidget {
  const CardsFilterBar({required this.onReset, super.key});

  /// Clears the search field and every filter.
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<CardsCubit>();
    return BlocBuilder<CardsCubit, CardsState>(
      buildWhen: (p, c) =>
          p.query.custodyFilter != c.query.custodyFilter ||
          p.query.destination != c.query.destination ||
          p.query.hasActiveCriteria != c.query.hasActiveCriteria,
      builder: (context, state) {
        final query = state.query;
        Widget custodyChip(CustodyFilter filter, String label) => ChoiceChip(
          label: Text(label),
          selected: query.custodyFilter == filter,
          onSelected: (_) => cubit.setCustodyFilter(filter),
        );
        Widget destinationChip(DeliveryDestination d, String label) =>
            FilterChip(
              label: Text(label),
              selected: query.destination == d,
              onSelected: (_) => cubit.toggleDestination(d),
            );
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            children: [
              custodyChip(CustodyFilter.active, l10n.filterAll),
              const SizedBox(width: AppSpacing.sm),
              custodyChip(CustodyFilter.inCustody, l10n.custodyInCustody),
              const SizedBox(width: AppSpacing.sm),
              custodyChip(
                CustodyFilter.notInLatestFile,
                l10n.custodyNotInLatestFile,
              ),
              const SizedBox(width: AppSpacing.md),
              destinationChip(
                DeliveryDestination.customer,
                l10n.destinationCustomer,
              ),
              const SizedBox(width: AppSpacing.sm),
              destinationChip(
                DeliveryDestination.bankBranch,
                l10n.destinationBankBranch,
              ),
              if (query.hasActiveCriteria) ...[
                const SizedBox(width: AppSpacing.sm),
                TextButton.icon(
                  onPressed: onReset,
                  icon: const Icon(Icons.filter_alt_off_outlined),
                  label: Text(l10n.cardsResetFilters),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
