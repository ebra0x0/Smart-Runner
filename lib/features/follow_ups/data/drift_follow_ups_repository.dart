import 'package:drift/drift.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/follow_ups/domain/entities/follow_up.dart';
import 'package:smart_runner/features/follow_ups/domain/repositories/follow_ups_repository.dart';

class DriftFollowUpsRepository implements FollowUpsRepository {
  DriftFollowUpsRepository({required AppDatabase database}) : _db = database;

  final AppDatabase _db;

  @override
  Stream<List<FollowUpReminder>> watchFollowUps({bool completed = false}) {
    final query =
        _db.select(_db.followUps).join([
            innerJoin(_db.cards, _db.cards.id.equalsExp(_db.followUps.cardId)),
          ])
          ..where(_db.followUps.isCompleted.equals(completed))
          ..orderBy([
            OrderingTerm.asc(_db.followUps.dueAt),
            OrderingTerm.asc(_db.followUps.id),
          ]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          _followUp(row.readTable(_db.followUps), row.readTable(_db.cards)),
      ],
    );
  }

  @override
  Stream<List<FollowUpReminder>> watchCardFollowUps(int cardId) {
    final query =
        _db.select(_db.followUps).join([
            innerJoin(_db.cards, _db.cards.id.equalsExp(_db.followUps.cardId)),
          ])
          ..where(
            _db.followUps.cardId.equals(cardId) &
                _db.followUps.isCompleted.equals(false),
          )
          ..orderBy([OrderingTerm.asc(_db.followUps.dueAt)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          _followUp(row.readTable(_db.followUps), row.readTable(_db.cards)),
      ],
    );
  }

  FollowUpReminder _followUp(FollowUp row, Card card) => FollowUpReminder(
    id: row.id,
    cardId: row.cardId,
    cardZip5: card.normalizedZip5,
    customerName: card.customerNameRaw,
    issueText: card.issueTextRaw,
    title: row.title,
    dueAt: row.dueAt,
    note: row.note,
    isCompleted: row.isCompleted,
    completedAt: row.completedAt,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );

  @override
  Stream<List<ContactAttemptInfo>> watchContactAttempts(int cardId) {
    final query = _db.select(_db.contactAttempts)
      ..where((a) => a.cardId.equals(cardId))
      ..orderBy([
        (a) => OrderingTerm.desc(a.attemptedAt),
        (a) => OrderingTerm.desc(a.id),
      ]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          ContactAttemptInfo(
            id: row.id,
            attemptedAt: row.attemptedAt,
            outcome: row.outcome,
            note: row.note,
            learnedPhone: row.learnedPhone,
            learnedAddress: row.learnedAddress,
          ),
      ],
    );
  }

  @override
  Stream<AppointmentInfo?> watchAppointment(int cardId) {
    final query = _db.select(_db.appointments)
      ..where((a) => a.cardId.equals(cardId))
      ..limit(1);
    return query.watchSingleOrNull().map(
      (row) => row == null
          ? null
          : AppointmentInfo(
              id: row.id,
              cardId: row.cardId,
              appointmentDate: row.appointmentDate,
              source: row.source,
              createdVia: row.createdVia,
              isMandatory: row.isMandatory,
              addressLabel: row.addressLabel,
              note: row.note,
              createdAt: row.createdAt,
              updatedAt: row.updatedAt,
            ),
    );
  }

  @override
  Future<List<Map<String, Object?>>> searchCards(String searchText) async {
    final text = searchText.trim().toLowerCase();
    final query = _db.select(_db.cards)
      ..where(
        (c) =>
            c.normalizedZip5.contains(text) |
            c.customerNameRaw.contains(text) |
            c.issueTextRaw.contains(text),
      )
      ..orderBy([(c) => OrderingTerm.asc(c.normalizedZip5)])
      ..limit(30);
    final rows = await query.get();
    return [
      for (final card in rows)
        {
          'id': card.id,
          'zip5': card.normalizedZip5,
          'name': card.customerNameRaw,
          'issueText': card.issueTextRaw,
        },
    ];
  }

  @override
  Future<int> createFollowUp({
    required int cardId,
    required String title,
    required DateTime dueAt,
    String? note,
  }) async {
    _validateFollowUp(cardId, title, dueAt);
    return _db
        .into(_db.followUps)
        .insert(
          FollowUpsCompanion.insert(
            cardId: cardId,
            title: title.trim(),
            dueAt: dueAt,
            note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
          ),
        );
  }

  void _validateFollowUp(int cardId, String title, DateTime dueAt) {
    if (title.trim().isEmpty) {
      throw ArgumentError('Follow-up title is required');
    }
  }

  @override
  Future<void> updateFollowUp({
    required int id,
    required String title,
    required DateTime dueAt,
    String? note,
  }) async {
    if (title.trim().isEmpty) {
      throw ArgumentError('Follow-up title is required');
    }
    await (_db.update(_db.followUps)..where((f) => f.id.equals(id))).write(
      FollowUpsCompanion(
        title: Value(title.trim()),
        dueAt: Value(dueAt),
        note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> completeFollowUp(int id) async {
    final now = DateTime.now();
    await (_db.update(_db.followUps)..where((f) => f.id.equals(id))).write(
      FollowUpsCompanion(
        isCompleted: const Value(true),
        completedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<void> deleteFollowUp(int id) async {
    await (_db.delete(_db.followUps)..where((f) => f.id.equals(id))).go();
  }

  @override
  Future<int> addContactAttempt({
    required int cardId,
    required DateTime attemptedAt,
    required ContactOutcome outcome,
    String? note,
    String? learnedPhone,
    String? learnedAddress,
  }) async {
    return _db.transaction(() async {
      final id = await _db
          .into(_db.contactAttempts)
          .insert(
            ContactAttemptsCompanion.insert(
              cardId: cardId,
              attemptedAt: attemptedAt,
              outcome: outcome,
              note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
              learnedPhone: Value(
                learnedPhone?.trim().isEmpty == true
                    ? null
                    : learnedPhone?.trim(),
              ),
              learnedAddress: Value(
                learnedAddress?.trim().isEmpty == true
                    ? null
                    : learnedAddress?.trim(),
              ),
            ),
          );
      if (learnedPhone?.trim().isNotEmpty == true) {
        await addPhone(cardId, learnedPhone!.trim());
      }
      if (learnedAddress?.trim().isNotEmpty == true) {
        await addAddress(cardId, learnedAddress!.trim());
      }
      return id;
    });
  }

  @override
  Future<void> addPhone(int cardId, String phone, {String? note}) async {
    final value = phone.trim();
    if (value.isEmpty) throw ArgumentError('Phone is required');
    await _db
        .into(_db.cardPhones)
        .insert(
          CardPhonesCompanion.insert(
            cardId: cardId,
            phone: value,
            source: PhoneSource.manual,
            note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
          ),
        );
  }

  @override
  Future<void> addAddress(int cardId, String address, {String? note}) async {
    final value = address.trim();
    if (value.isEmpty) throw ArgumentError('Address is required');
    await _db
        .into(_db.localAddresses)
        .insert(
          LocalAddressesCompanion.insert(
            cardId: cardId,
            kind: LocalAddressKind.corrected,
            address: value,
            note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
          ),
        );
  }

  @override
  Future<void> saveAppointment({
    required int cardId,
    required DateTime appointmentDate,
    required AppointmentSource source,
    required AppointmentCreatedVia createdVia,
    required bool isMandatory,
    String? addressLabel,
    String? note,
  }) async {
    await _db.transaction(() async {
      final existing =
          await (_db.select(_db.appointments)
                ..where((a) => a.cardId.equals(cardId))
                ..limit(1))
              .getSingleOrNull();
      if (existing == null) {
        await _db
            .into(_db.appointments)
            .insert(
              AppointmentsCompanion.insert(
                cardId: cardId,
                source: source,
                createdVia: createdVia,
                appointmentDate: appointmentDate,
                addressLabel: Value(
                  addressLabel?.trim().isEmpty == true
                      ? null
                      : addressLabel?.trim(),
                ),
                isMandatory: Value(isMandatory),
                note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
              ),
            );
      } else {
        await (_db.update(
          _db.appointments,
        )..where((a) => a.id.equals(existing.id))).write(
          AppointmentsCompanion(
            source: Value(source),
            createdVia: Value(createdVia),
            appointmentDate: Value(appointmentDate),
            addressLabel: Value(
              addressLabel?.trim().isEmpty == true
                  ? null
                  : addressLabel?.trim(),
            ),
            isMandatory: Value(isMandatory),
            note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
    });
  }

  @override
  Future<void> deleteAppointment(int cardId) async {
    await (_db.delete(
      _db.appointments,
    )..where((a) => a.cardId.equals(cardId))).go();
  }
}
