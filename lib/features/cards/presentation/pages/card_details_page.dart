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
import 'package:smart_runner/features/follow_ups/domain/entities/follow_up.dart'
    hide AppointmentInfo;
import 'package:smart_runner/features/follow_ups/domain/repositories/follow_ups_repository.dart';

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
        followUpsRepository: context.read<FollowUpsRepository>(),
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
        _Section(
          title: l10n.followUpSection,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                FilledButton.tonal(
                  onPressed: () => _showCardFollowUp(context),
                  child: Text(l10n.followUpCreate),
                ),
                OutlinedButton(
                  onPressed: () => _showContactAttempt(context),
                  child: Text(l10n.contactAdd),
                ),
                OutlinedButton(
                  onPressed: () => _showPhone(context),
                  child: Text(l10n.phoneAdd),
                ),
                OutlinedButton(
                  onPressed: () => _showAddress(context),
                  child: Text(l10n.addressAdd),
                ),
                OutlinedButton(
                  onPressed: () => _showAppointment(context, d.appointment),
                  child: Text(
                    d.appointment == null
                        ? l10n.appointmentCreate
                        : l10n.appointmentReschedule,
                  ),
                ),
              ],
            ),
          ],
        ),
        _Section(
          title: l10n.followUpPending,
          children: [
            StreamBuilder<List<FollowUpReminder>>(
              stream: context.read<FollowUpsRepository>().watchCardFollowUps(
                d.id,
              ),
              builder: (context, snapshot) {
                final items = snapshot.data ?? const [];
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                if (items.isEmpty) return Text(l10n.followUpEmpty);
                return Column(
                  children: [
                    for (final item in items)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(item.title),
                        subtitle: Text(
                          '${formatDate(item.dueAt)} '
                          '${TimeOfDay.fromDateTime(item.dueAt).format(context)}',
                        ),
                        trailing: IconButton(
                          tooltip: l10n.followUpComplete,
                          icon: const Icon(Icons.check_circle_outline),
                          onPressed: () => context
                              .read<FollowUpsRepository>()
                              .completeFollowUp(item.id),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
        _Section(
          title: l10n.contactHistory,
          children: [
            StreamBuilder<List<ContactAttemptInfo>>(
              stream: context.read<FollowUpsRepository>().watchContactAttempts(
                d.id,
              ),
              builder: (context, snapshot) {
                final items = snapshot.data ?? const [];
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                if (items.isEmpty) return Text(l10n.contactEmpty);
                return Column(
                  children: [
                    for (final item in items)
                      _InfoRow(
                        l10n.contactOutcomeLabel(item.outcome),
                        '${formatDate(item.attemptedAt)}'
                        ' · ${l10n.contactChannelLabel(item.channel)}'
                        '${item.note == null ? '' : '\n${item.note}'}'
                        '${item.learnedPhone == null ? '' : '\n${l10n.labelPhone}: ${item.learnedPhone}'}'
                        '${item.learnedAddress == null ? '' : '\n${l10n.labelCompanyAddress}: ${item.learnedAddress}'}',
                        ltr: true,
                      ),
                  ],
                );
              },
            ),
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

  Future<void> _showContactAttempt(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<CardDetailsCubit>();
    final messenger = ScaffoldMessenger.of(context);
    ContactOutcome outcome = ContactOutcome.noAnswer;
    ContactChannel channel = ContactChannel.phoneCall;
    final note = TextEditingController();
    final phone = TextEditingController();
    final address = TextEditingController();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<ContactOutcome>(
                  initialValue: outcome,
                  decoration: InputDecoration(
                    labelText: l10n.contactOutcome,
                    border: const OutlineInputBorder(),
                  ),
                  items: ContactOutcome.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(l10n.contactOutcomeLabel(value)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setSheetState(() => outcome = value);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<ContactChannel>(
                  initialValue: channel,
                  decoration: InputDecoration(
                    labelText: l10n.contactChannel,
                    border: const OutlineInputBorder(),
                  ),
                  items: [ContactChannel.phoneCall, ContactChannel.whatsapp]
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(l10n.contactChannelLabel(value)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setSheetState(() => channel = value);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: note,
                  decoration: InputDecoration(
                    labelText: l10n.followUpNote,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: l10n.phoneOptional,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: address,
                  textDirection: TextDirection.rtl,
                  decoration: InputDecoration(
                    labelText: l10n.addressOptional,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  onPressed: () => Navigator.pop(sheetContext, true),
                  child: Text(l10n.contactSave),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (confirmed == true) {
      final ok = await cubit.addContactAttempt(
        outcome: outcome,
        channel: channel,
        note: note.text,
        learnedPhone: phone.text,
        learnedAddress: address.text,
      );
      if (context.mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(ok ? l10n.contactSaved : l10n.errorUnexpected),
          ),
        );
      }
    }
    note.dispose();
    phone.dispose();
    address.dispose();
  }

  Future<void> _showPhone(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<CardDetailsCubit>();
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.phoneAdd),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(labelText: l10n.phoneOptional),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.notesCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.notesSave),
          ),
        ],
      ),
    );
    if (confirmed == true && controller.text.trim().isNotEmpty) {
      if (!context.mounted) {
        controller.dispose();
        return;
      }
      await cubit.addPhone(controller.text);
    }
    controller.dispose();
  }

  Future<void> _showAddress(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<CardDetailsCubit>();
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.addressAdd),
        content: TextField(
          controller: controller,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(labelText: l10n.addressOptional),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.notesCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.notesSave),
          ),
        ],
      ),
    );
    if (confirmed == true && controller.text.trim().isNotEmpty) {
      if (!context.mounted) {
        controller.dispose();
        return;
      }
      await cubit.addAddress(controller.text);
    }
    controller.dispose();
  }

  Future<void> _showAppointment(
    BuildContext context,
    AppointmentInfo? existing,
  ) async {
    final l10n = context.l10n;
    final cubit = context.read<CardDetailsCubit>();
    DateTime date = existing?.date ?? DateTime.now();
    AppointmentSource source = existing?.source ?? AppointmentSource.customer;
    bool mandatory = existing?.isMandatory ?? true;
    final address = TextEditingController(text: existing?.addressLabel ?? '');
    final note = TextEditingController(text: existing?.note ?? '');
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now().subtract(
                      const Duration(days: 365),
                    ),
                    lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                    initialDate: date,
                  );
                  if (picked != null) setSheetState(() => date = picked);
                },
                child: Text(formatDate(date)),
              ),
              DropdownButtonFormField<AppointmentSource>(
                initialValue: source,
                decoration: InputDecoration(labelText: l10n.appointmentSource),
                items: AppointmentSource.values
                    .map(
                      (value) => DropdownMenuItem(
                        value: value,
                        child: Text(l10n.appointmentSourceLabel(value)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setSheetState(() => source = value);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: mandatory,
                title: Text(l10n.appointmentMandatory),
                onChanged: (value) => setSheetState(() => mandatory = value),
              ),
              TextField(
                controller: address,
                decoration: InputDecoration(
                  labelText: l10n.labelAppointmentAddress,
                ),
              ),
              TextField(
                controller: note,
                decoration: InputDecoration(labelText: l10n.followUpNote),
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: () => Navigator.pop(sheetContext, true),
                child: Text(l10n.notesSave),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true) {
      if (!context.mounted) {
        address.dispose();
        note.dispose();
        return;
      }
      final result = await cubit.saveAppointment(
        date: date,
        source: source,
        isMandatory: mandatory,
        addressLabel: address.text,
        note: note.text,
      );
      if (context.mounted) {
        final message = switch (result) {
          AppointmentSaveResult.saved => l10n.notesSave,
          AppointmentSaveResult.customerAppointmentPriority =>
            l10n.appointmentCustomerPriority,
          AppointmentSaveResult.failure => l10n.errorUnexpected,
          AppointmentSaveResult.repositoryUnavailable => l10n.errorUnexpected,
        };
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    }
    address.dispose();
    note.dispose();
  }

  Future<void> _showCardFollowUp(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<CardDetailsCubit>();
    final title = TextEditingController();
    final note = TextEditingController();
    DateTime date = DateTime.now();
    TimeOfDay time = TimeOfDay.now();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                decoration: InputDecoration(
                  labelText: l10n.followUpDescription,
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          firstDate: DateTime.now().subtract(
                            const Duration(days: 365),
                          ),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365 * 5),
                          ),
                          initialDate: date,
                        );
                        if (picked != null) setSheetState(() => date = picked);
                      },
                      child: Text(formatDate(date)),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: time,
                        );
                        if (picked != null) setSheetState(() => time = picked);
                      },
                      child: Text(time.format(context)),
                    ),
                  ),
                ],
              ),
              TextField(
                controller: note,
                decoration: InputDecoration(labelText: l10n.followUpNote),
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: () => Navigator.pop(sheetContext, true),
                child: Text(l10n.followUpSave),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true && title.text.trim().isNotEmpty) {
      if (!context.mounted) {
        title.dispose();
        note.dispose();
        return;
      }
      await cubit.createFollowUp(
        title: title.text,
        dueAt: DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        ),
        note: note.text,
      );
    }
    title.dispose();
    note.dispose();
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
