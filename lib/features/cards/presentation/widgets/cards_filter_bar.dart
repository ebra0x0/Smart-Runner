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
          p.query.followUpFilter != c.query.followUpFilter ||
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
        Widget followUpChip(CardFollowUpFilter filter, String label) =>
            ChoiceChip(
              label: Text(label),
              selected: query.followUpFilter == filter,
              onSelected: (_) => cubit.setFollowUpFilter(filter),
            );
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  custodyChip(CustodyFilter.active, l10n.filterAll),
                  custodyChip(CustodyFilter.inCustody, l10n.custodyInCustody),
                  custodyChip(
                    CustodyFilter.notInLatestFile,
                    l10n.custodyNotInLatestFile,
                  ),
                  destinationChip(
                    DeliveryDestination.customer,
                    l10n.destinationCustomer,
                  ),
                  destinationChip(
                    DeliveryDestination.bankBranch,
                    l10n.destinationBankBranch,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  followUpChip(CardFollowUpFilter.all, l10n.filterAll),
                  followUpChip(
                    CardFollowUpFilter.hasPending,
                    l10n.cardsFilterHasFollowUp,
                  ),
                  followUpChip(
                    CardFollowUpFilter.overdue,
                    l10n.cardsFilterOverdue,
                  ),
                  followUpChip(
                    CardFollowUpFilter.dueToday,
                    l10n.cardsFilterDueToday,
                  ),
                  if (query.hasActiveCriteria)
                    TextButton.icon(
                      onPressed: onReset,
                      icon: const Icon(Icons.filter_alt_off_outlined),
                      label: Text(l10n.cardsResetFilters),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
