import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/theme/app_spacing.dart';
import 'package:smart_runner/features/follow_ups/domain/entities/follow_up.dart';
import 'package:smart_runner/features/follow_ups/domain/repositories/follow_ups_repository.dart';
import 'package:smart_runner/features/follow_ups/presentation/cubit/follow_ups_cubit.dart';
import 'package:smart_runner/features/follow_ups/presentation/cubit/follow_ups_state.dart';

enum FollowUpTimeCategory { overdue, today, upcoming }

FollowUpTimeCategory classifyFollowUpTime(
  DateTime dueAt,
  DateTime current, {
  bool isCompleted = false,
}) {
  if (isCompleted) return FollowUpTimeCategory.upcoming;
  final dueDay = DateTime(dueAt.year, dueAt.month, dueAt.day);
  final currentDay = DateTime(current.year, current.month, current.day);
  if (dueDay.isBefore(currentDay)) return FollowUpTimeCategory.overdue;
  if (dueDay.isAtSameMomentAs(currentDay)) {
    return dueAt.isBefore(current)
        ? FollowUpTimeCategory.overdue
        : FollowUpTimeCategory.today;
  }
  return FollowUpTimeCategory.upcoming;
}

class FollowUpsPage extends StatelessWidget {
  const FollowUpsPage({required this.onOpenCard, super.key});

  final ValueChanged<int> onOpenCard;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          FollowUpsCubit(context.read<FollowUpsRepository>())..start(),
      child: _FollowUpsView(onOpenCard: onOpenCard),
    );
  }
}

class _FollowUpsView extends StatelessWidget {
  const _FollowUpsView({required this.onOpenCard});

  final ValueChanged<int> onOpenCard;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.followUpCreate),
      ),
      body: BlocBuilder<FollowUpsCubit, FollowUpsState>(
        builder: (context, state) {
          switch (state.status) {
            case FollowUpsStatus.loading:
              return const Center(child: CircularProgressIndicator());
            case FollowUpsStatus.failure:
              return Center(
                child: FilledButton(
                  onPressed: context.read<FollowUpsCubit>().start,
                  child: Text(l10n.followUpRetry),
                ),
              );
            case FollowUpsStatus.success:
              final now = DateTime.now();
              final pending = state.pending;
              final overdue = pending
                  .where(
                    (r) =>
                        classifyFollowUpTime(r.dueAt, now) ==
                        FollowUpTimeCategory.overdue,
                  )
                  .toList();
              final today = pending
                  .where(
                    (r) =>
                        classifyFollowUpTime(r.dueAt, now) ==
                        FollowUpTimeCategory.today,
                  )
                  .toList();
              final upcoming = pending
                  .where(
                    (r) =>
                        classifyFollowUpTime(r.dueAt, now) ==
                        FollowUpTimeCategory.upcoming,
                  )
                  .toList();
              if (pending.isEmpty && state.completed.isEmpty) {
                return Center(child: Text(l10n.followUpEmpty));
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  96,
                ),
                children: [
                  if (overdue.isNotEmpty)
                    _Section(
                      title: l10n.followUpOverdue,
                      items: overdue,
                      onOpenCard: onOpenCard,
                    ),
                  if (today.isNotEmpty)
                    _Section(
                      title: l10n.followUpToday,
                      items: today,
                      onOpenCard: onOpenCard,
                    ),
                  if (upcoming.isNotEmpty)
                    _Section(
                      title: l10n.followUpUpcoming,
                      items: upcoming,
                      onOpenCard: onOpenCard,
                    ),
                  if (state.completed.isNotEmpty)
                    _Section(
                      title: l10n.followUpCompleted,
                      items: state.completed,
                      onOpenCard: onOpenCard,
                      completed: true,
                    ),
                ],
              );
          }
        },
      ),
    );
  }

  Future<void> _showForm(BuildContext context) async {
    final repo = context.read<FollowUpsRepository>();
    final cubit = context.read<FollowUpsCubit>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: _FollowUpForm(repository: repo),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.items,
    required this.onOpenCard,
    this.completed = false,
  });

  final String title;
  final List<FollowUpReminder> items;
  final ValueChanged<int> onOpenCard;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        for (final item in items)
          Card(
            child: ListTile(
              onTap: () => onOpenCard(item.cardId),
              title: Text(item.title),
              subtitle: Text(
                '${item.customerName ?? l10n.cardNoName} · ${item.cardZip5}'
                '${item.issueText == null ? '' : ' · ${item.issueText}'}\n'
                '${completed ? l10n.followUpCompletedAt : l10n.followUpDueAt}: '
                '${_formatDate(context, completed ? item.completedAt ?? item.dueAt : item.dueAt)}',
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'complete') {
                    await context.read<FollowUpsCubit>().complete(item.id);
                  } else if (value == 'edit') {
                    await _edit(context, item);
                  } else if (value == 'delete') {
                    await _confirmDelete(context, item);
                  }
                },
                itemBuilder: (_) => [
                  if (!completed)
                    PopupMenuItem(
                      value: 'complete',
                      child: Text(l10n.followUpComplete),
                    ),
                  PopupMenuItem(value: 'edit', child: Text(l10n.followUpEdit)),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(l10n.followUpDelete),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _edit(BuildContext context, FollowUpReminder item) async {
    final cubit = context.read<FollowUpsCubit>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: _FollowUpForm(
          repository: context.read<FollowUpsRepository>(),
          item: item,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    FollowUpReminder item,
  ) async {
    final l10n = context.l10n;
    final cubit = context.read<FollowUpsCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.followUpDelete),
        content: Text(l10n.followUpDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.notesCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.followUpDelete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      if (!context.mounted) return;
      await cubit.delete(item.id);
    }
  }
}

String _formatDate(BuildContext context, DateTime date) => DateFormat.yMMMd(
  Localizations.localeOf(context).languageCode,
).add_Hm().format(date);

class _FollowUpForm extends StatefulWidget {
  const _FollowUpForm({required this.repository, this.item});

  final FollowUpsRepository repository;
  final FollowUpReminder? item;

  @override
  State<_FollowUpForm> createState() => _FollowUpFormState();
}

class _FollowUpFormState extends State<_FollowUpForm> {
  final _search = TextEditingController();
  final _title = TextEditingController();
  final _note = TextEditingController();
  int? _cardId;
  DateTime? _date;
  TimeOfDay? _time;
  List<Map<String, Object?>> _cards = [];
  bool _saving = false;
  Timer? _searchTimer;
  int _searchGeneration = 0;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item != null) {
      _cardId = item.cardId;
      _title.text = item.title;
      _note.text = item.note ?? '';
      _date = item.dueAt;
      _time = TimeOfDay.fromDateTime(item.dueAt);
    }
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _search.dispose();
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _searchCards(String text) async {
    _cardId = null;
    _searchTimer?.cancel();
    final generation = ++_searchGeneration;
    if (mounted) setState(() => _cards = []);
    if (text.trim().isEmpty) {
      if (mounted) setState(() => _cards = []);
      return;
    }
    _searchTimer = Timer(const Duration(milliseconds: 300), () async {
      final cards = await widget.repository.searchCards(text);
      if (!mounted || generation != _searchGeneration) return;
      setState(() => _cards = cards);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final item = widget.item;
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (item == null) ...[
              TextField(
                controller: _search,
                onChanged: _searchCards,
                decoration: InputDecoration(
                  labelText: l10n.followUpSelectCard,
                  prefixIcon: const Icon(Icons.search),
                  border: const OutlineInputBorder(),
                ),
              ),
              for (final card in _cards)
                ListTile(
                  title: Text(card['name']?.toString() ?? l10n.cardNoName),
                  subtitle: Text(
                    '${card['zip5']} · ${card['issueText'] ?? ''}',
                  ),
                  onTap: () => setState(() {
                    _cardId = card['id'] as int;
                    _search.text = '${card['name'] ?? ''} · ${card['zip5']}';
                    _cards = [];
                  }),
                ),
              const SizedBox(height: AppSpacing.sm),
            ],
            TextField(
              controller: _title,
              decoration: InputDecoration(
                labelText: l10n.followUpDescription,
                border: const OutlineInputBorder(),
              ),
              maxLength: 200,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        firstDate: DateTime.now().subtract(
                          const Duration(days: 365),
                        ),
                        lastDate: DateTime.now().add(
                          const Duration(days: 365 * 5),
                        ),
                        initialDate: _date ?? DateTime.now(),
                      );
                      if (date != null) setState(() => _date = date);
                    },
                    child: Text(
                      _date == null
                          ? l10n.followUpDate
                          : DateFormat.yMMMd().format(_date!),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: _time ?? TimeOfDay.now(),
                      );
                      if (time != null) setState(() => _time = time);
                    },
                    child: Text(
                      _time == null
                          ? l10n.followUpTime
                          : _time!.format(context),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _note,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: l10n.followUpNote,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? l10n.followUpSaving : l10n.followUpSave),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    if ((_cardId == null && widget.item == null) ||
        _title.text.trim().isEmpty ||
        _date == null ||
        _time == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.followUpValidation)));
      return;
    }
    setState(() => _saving = true);
    final dueAt = DateTime(
      _date!.year,
      _date!.month,
      _date!.day,
      _time!.hour,
      _time!.minute,
    );
    final ok = widget.item == null
        ? await context.read<FollowUpsCubit>().create(
            cardId: _cardId!,
            title: _title.text,
            dueAt: dueAt,
            note: _note.text,
          )
        : await context.read<FollowUpsCubit>().update(
            id: widget.item!.id,
            title: _title.text,
            dueAt: dueAt,
            note: _note.text,
          );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop();
    if (!ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.errorUnexpected)));
    }
  }
}
