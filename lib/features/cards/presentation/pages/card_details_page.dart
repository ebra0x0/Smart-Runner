import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/localization/generated/app_localizations.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/theme/app_spacing.dart';
import 'package:smart_runner/features/cards/domain/entities/card_details.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';
import 'package:smart_runner/features/cards/domain/usecases/update_card_notes.dart';
import 'package:smart_runner/features/cards/presentation/cubit/card_details_cubit.dart';
import 'package:smart_runner/features/cards/presentation/cubit/card_details_state.dart';
import 'package:smart_runner/features/cards/presentation/labels/card_labels.dart';

const String _empty = '—';

class CardDetailsPage extends StatelessWidget {
  const CardDetailsPage({required this.cardId, super.key});

  final int cardId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CardDetailsCubit>(
      create: (context) => CardDetailsCubit.fromRepository(
        context.read<CardsRepository>(),
        cardId,
      )..start(),
      child: const _DetailsView(),
    );
  }
}

class _DetailsView extends StatelessWidget {
  const _DetailsView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.detailsTitle)),
      body: BlocBuilder<CardDetailsCubit, CardDetailsState>(
        builder: (context, state) {
          switch (state.status) {
            case CardDetailsStatus.loading:
              return const Center(child: CircularProgressIndicator());
            case CardDetailsStatus.notFound:
              return Center(child: Text(l10n.detailsNotFound));
            case CardDetailsStatus.failure:
              return Center(child: Text(l10n.errorUnexpected));
            case CardDetailsStatus.loaded:
              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: _DetailsBody(details: state.details!),
                ),
              );
          }
        },
      ),
    );
  }
}

class _DetailsBody extends StatelessWidget {
  const _DetailsBody({required this.details});

  final CardDetails details;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final d = details;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (d.custodyStatus == CustodyStatus.notInLatestFile)
          _Section(
            title: l10n.missingCardDecisionTitle,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: Theme.of(context).colorScheme.tertiary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(l10n.cardsMissingHint)),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  OutlinedButton(
                    onPressed: () =>
                        _resolveMissingCard(context, keepInApp: true),
                    child: Text(l10n.missingCardKeep),
                  ),
                  FilledButton.tonal(
                    onPressed: () => _confirmRemoveMissingCard(context),
                    child: Text(l10n.missingCardRemove),
                  ),
                ],
              ),
            ],
          ),
        _Section(
          title: l10n.detailsCompanySection,
          note: l10n.detailsCompanyNote,
          children: [
            _InfoRow(l10n.labelZip5, d.zip5, ltr: true),
            _InfoRow(l10n.labelCustomerName, d.customerName),
            _InfoRow(l10n.labelIssueText, d.issueText),
            _InfoRow(l10n.labelIssueCode, d.issueCode, ltr: true),
            _InfoRow(l10n.labelIssueType, d.issueType),
            _InfoRow(l10n.labelRunner, d.runner, ltr: true),
            _InfoRow(l10n.labelCompanyAddress, d.companyAddress),
            _InfoRow(l10n.labelSorResult, d.sorResult),
            _InfoRow(l10n.labelSorDate, d.sorDate, ltr: true),
            _InfoRow(l10n.labelCcResult, d.ccResult),
            _InfoRow(l10n.labelCcApp, d.ccApp, ltr: true),
            _InfoRow(l10n.labelReceiving, d.receiving, ltr: true),
            _InfoRow(l10n.labelFirstDay, d.firstDay, ltr: true),
            _InfoRow(l10n.labelFinal, d.finalDate, ltr: true),
            _InfoRow(l10n.labelFinalGov, d.finalGov, ltr: true),
          ],
        ),
        _Section(
          title: l10n.detailsCustodySection,
          children: [
            _InfoRow(
              l10n.labelCustodyStatus,
              l10n.custodyStatusLabel(d.custodyStatus),
            ),
            _InfoRow(l10n.labelOrigin, l10n.originLabel(d.origin)),
            _InfoRow(
              l10n.labelDestination,
              l10n.destinationLabel(d.destination),
            ),
            if (d.isUrgent) _InfoRow(l10n.badgeUrgent, l10n.valueYes),
          ],
        ),
        _Section(
          title: l10n.detailsLocalSection,
          note: l10n.detailsLocalNote,
          children: [
            _NotesEditor(notes: d.localNotes),
            for (final a in d.localAddresses)
              _InfoRow(
                l10n.addressKindLabel(a.kind),
                a.note == null ? a.address : '${a.address}\n${a.note}',
              ),
            for (final p in d.phones)
              _InfoRow(
                l10n.labelPhone,
                p.note == null ? p.phone : '${p.phone} (${p.note})',
                ltr: true,
              ),
            if (d.appointment != null)
              ..._appointmentRows(l10n, d.appointment!),
            if (d.contactAttemptCount > 0)
              _InfoRow(
                l10n.labelContactAttempts,
                d.contactAttemptCount.toString(),
              ),
            if (d.deliveryAttemptCount > 0)
              _InfoRow(
                l10n.labelDeliveryAttempts,
                d.deliveryAttemptCount.toString(),
              ),
            if (d.closing != null) ..._closingRows(l10n, d.closing!),
          ],
        ),
      ],
    );
  }

  Future<void> _resolveMissingCard(
    BuildContext context, {
    required bool keepInApp,
  }) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await context.read<CardDetailsCubit>().resolveMissingCard(
      keepInApp: keepInApp,
    );
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok ? l10n.missingCardResolved : l10n.errorUnexpected),
      ),
    );
  }

  Future<void> _confirmRemoveMissingCard(BuildContext context) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.missingCardRemove),
        content: Text(l10n.missingCardRemoveDescription),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.notesCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.missingCardRemove),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _resolveMissingCard(context, keepInApp: false);
    }
  }

  List<Widget> _appointmentRows(AppLocalizations l10n, AppointmentInfo a) => [
    _InfoRow(
      l10n.labelAppointment,
      '${formatDate(a.date)} · '
      '${a.isMandatory ? l10n.appointmentMandatory : l10n.appointmentFlexible} · '
      '${l10n.appointmentSourceLabel(a.source)}',
    ),
    if (a.addressLabel != null && a.addressLabel!.isNotEmpty)
      _InfoRow(l10n.labelAppointmentAddress, a.addressLabel),
  ];

  List<Widget> _closingRows(AppLocalizations l10n, ClosingInfo c) => [
    _InfoRow(
      l10n.labelClosing,
      '${l10n.closingOutcomeLabel(c.outcome)} · '
      '${c.closedInCompanySystem ? l10n.closingClosed : l10n.closingNotClosed}',
    ),
    if (c.outcome == ClosingOutcome.delivered)
      _InfoRow(
        l10n.labelVoucher,
        c.voucherHandedOver ? l10n.voucherHandedOver : l10n.voucherPending,
      ),
    if (c.returnReason != null && c.returnReason!.isNotEmpty)
      _InfoRow(l10n.labelReturnReason, c.returnReason),
  ];
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.note});

  final String title;
  final String? note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  note!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, {this.ltr = false});

  final String label;
  final String? value;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = (value == null || value!.trim().isEmpty) ? _empty : value!;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          SelectableText(
            text,
            textDirection: ltr && text != _empty ? TextDirection.ltr : null,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _NotesEditor extends StatefulWidget {
  const _NotesEditor({required this.notes});

  final String? notes;

  @override
  State<_NotesEditor> createState() => _NotesEditorState();
}

class _NotesEditorState extends State<_NotesEditor> {
  late final TextEditingController _controller = TextEditingController();
  bool _editing = false;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _startEditing() {
    _controller.text = widget.notes ?? '';
    setState(() => _editing = true);
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final cubit = context.read<CardDetailsCubit>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    final ok = await cubit.saveNotes(_controller.text);
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (ok) _editing = false;
    });
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorUnexpected)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    if (_editing) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              enabled: !_saving,
              minLines: 3,
              maxLines: 8,
              maxLength: UpdateCardNotes.maxLength,
              decoration: InputDecoration(
                labelText: l10n.labelLocalNotes,
                hintText: l10n.notesHint,
                border: const OutlineInputBorder(),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _saving
                      ? null
                      : () => setState(() => _editing = false),
                  child: Text(l10n.notesCancel),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(l10n.notesSave),
                ),
              ],
            ),
          ],
        ),
      );
    }
    final hasNotes = widget.notes != null && widget.notes!.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.labelLocalNotes,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(hasNotes ? widget.notes! : l10n.notesEmpty),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.notesEdit,
            icon: const Icon(Icons.edit_outlined),
            onPressed: _startEditing,
          ),
        ],
      ),
    );
  }
}
