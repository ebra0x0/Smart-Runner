import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/follow_ups/data/drift_follow_ups_repository.dart';

void main() {
  late AppDatabase db;
  late DriftFollowUpsRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftFollowUpsRepository(database: db);
  });

  tearDown(() => db.close());

  Future<int> insertCard() => db
      .into(db.cards)
      .insert(
        CardsCompanion.insert(
          zip5Raw: 'AA111',
          normalizedZip5: 'AA111',
          origin: CardOrigin.imported,
          itemKind: ItemKind.card,
          custodyStatus: CustodyStatus.inCustody,
          customerNameRaw: const Value('Ahmed'),
        ),
      );

  test('creates, completes, edits and deletes reminders', () async {
    final cardId = await insertCard();
    final due = DateTime(2026, 12, 12, 15, 30);
    final id = await repository.createFollowUp(
      cardId: cardId,
      title: 'Call customer',
      dueAt: due,
      note: 'Try alternate number',
    );

    var items = await repository.watchFollowUps().first;
    expect(items.single.title, 'Call customer');
    expect(items.single.cardZip5, 'AA111');

    await repository.updateFollowUp(
      id: id,
      title: 'Confirm address',
      dueAt: due.add(const Duration(hours: 1)),
    );
    await repository.completeFollowUp(id);
    items = await repository.watchFollowUps(completed: true).first;
    expect(items.single.title, 'Confirm address');
    expect(items.single.completedAt, isNotNull);

    await repository.deleteFollowUp(id);
    expect(await repository.watchFollowUps(completed: true).first, isEmpty);
  });

  test(
    'contact attempts append and add local details transactionally',
    () async {
      final cardId = await insertCard();
      await repository.addContactAttempt(
        cardId: cardId,
        attemptedAt: DateTime(2026, 12, 11, 10),
        outcome: ContactOutcome.noAnswer,
      );
      await repository.addContactAttempt(
        cardId: cardId,
        attemptedAt: DateTime(2026, 12, 11, 11),
        outcome: ContactOutcome.locationChanged,
        learnedPhone: '01012345678',
        learnedAddress: 'Local corrected address',
      );

      final attempts = await repository.watchContactAttempts(cardId).first;
      expect(attempts, hasLength(2));
      expect(attempts.first.outcome, ContactOutcome.locationChanged);
      expect(
        (await db.select(db.cardPhones).get()).single.phone,
        '01012345678',
      );
      expect(
        (await db.select(db.localAddresses).get()).single.address,
        'Local corrected address',
      );
    },
  );

  test('appointment is created once and can be rescheduled', () async {
    final cardId = await insertCard();
    await repository.saveAppointment(
      cardId: cardId,
      appointmentDate: DateTime(2026, 12, 15),
      source: AppointmentSource.supervisor,
      createdVia: AppointmentCreatedVia.manual,
      isMandatory: true,
      addressLabel: 'Customer address',
    );
    await repository.saveAppointment(
      cardId: cardId,
      appointmentDate: DateTime(2026, 12, 16),
      source: AppointmentSource.customer,
      createdVia: AppointmentCreatedVia.manual,
      isMandatory: false,
    );

    final appointments = await db.select(db.appointments).get();
    expect(appointments, hasLength(1));
    expect(appointments.single.source, AppointmentSource.customer);
    expect(appointments.single.appointmentDate.day, 16);
  });

  test('card missing reconciliation does not delete reminders', () async {
    final cardId = await insertCard();
    await repository.createFollowUp(
      cardId: cardId,
      title: 'Keep after import',
      dueAt: DateTime(2026, 12, 20),
    );
    await (db.update(db.cards)..where((c) => c.id.equals(cardId))).write(
      const CardsCompanion(custodyStatus: Value(CustodyStatus.notInLatestFile)),
    );
    expect(
      (await repository.watchCardFollowUps(cardId).first).single.title,
      'Keep after import',
    );
  });
}
