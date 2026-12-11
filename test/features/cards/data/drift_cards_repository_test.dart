import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:excel/excel.dart' as xlsx;
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/cards/data/drift_cards_repository.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';
import 'package:smart_runner/features/excel_import/data/card_import_service.dart';

import '../../../helpers/test_helpers.dart';

Uint8List workbookBytes(List<List<String>> rows) {
  final workbook = xlsx.Excel.createExcel();
  final sheet = workbook[workbook.getDefaultSheet()!];
  for (final row in rows) {
    sheet.appendRow(
      row.map<xlsx.CellValue?>((cell) => xlsx.TextCellValue(cell)).toList(),
    );
  }
  return Uint8List.fromList(workbook.encode()!);
}

void main() {
  late AppDatabase db;
  late DriftCardsRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftCardsRepository(database: db, logger: RecordingLogger());
  });
  tearDown(() => db.close());

  Future<int> insertCard(
    String zip, {
    String? name,
    String? issueText,
    String? issueCode,
    String? address,
    CustodyStatus status = CustodyStatus.inCustody,
    DeliveryDestination? destination,
  }) => db
      .into(db.cards)
      .insert(
        CardsCompanion.insert(
          zip5Raw: zip,
          normalizedZip5: zip.toUpperCase(),
          origin: CardOrigin.imported,
          itemKind: ItemKind.card,
          custodyStatus: status,
          customerNameRaw: Value(name),
          issueTextRaw: Value(issueText),
          issueRaw: Value(issueCode),
          companyAddressRaw: Value(address),
          destination: destination == null
              ? const Value.absent()
              : Value(destination),
        ),
      );

  Future<List<String>> zips(CardsQuery query) async =>
      (await repository.watchCards(query).first).map((c) => c.zip5).toList();

  group('list queries', () {
    setUp(() async {
      await insertCard('BB222', name: 'Mona Samir', issueText: 'Bank B Credit');
      await insertCard(
        'AA111',
        name: 'أحمد علي',
        issueText: 'Bank A Debit',
        issueCode: 'DBT',
      );
      await insertCard(
        'CC333',
        name: 'Karim',
        status: CustodyStatus.notInLatestFile,
        destination: DeliveryDestination.bankBranch,
      );
      await insertCard('DD444', name: 'Done', status: CustodyStatus.returned);
    });

    test('orders by ZIP5 and hides statuses outside the default set', () async {
      expect(await zips(const CardsQuery()), ['AA111', 'BB222', 'CC333']);
    });

    test('notInLatestFile cards stay visible and are not altered', () async {
      final cards = await repository.watchCards(const CardsQuery()).first;
      final missing = cards.firstWhere((c) => c.zip5 == 'CC333');
      expect(missing.custodyStatus, CustodyStatus.notInLatestFile);
    });

    test(
      'search matches ZIP5, name (incl. Arabic), bank/card, case-insensitively',
      () async {
        expect(await zips(const CardsQuery(searchText: 'bb2')), ['BB222']);
        expect(await zips(const CardsQuery(searchText: 'MONA')), ['BB222']);
        expect(await zips(const CardsQuery(searchText: 'أحمد')), ['AA111']);
        expect(await zips(const CardsQuery(searchText: 'bank a')), ['AA111']);
        expect(await zips(const CardsQuery(searchText: 'dbt')), ['AA111']);
      },
    );

    test('LIKE wildcards in the search text are matched literally', () async {
      expect(await zips(const CardsQuery(searchText: '%')), isEmpty);
      expect(await zips(const CardsQuery(searchText: '_')), isEmpty);
    });

    test('filters combine with each other and with search', () async {
      expect(
        await zips(const CardsQuery(custodyFilter: CustodyFilter.inCustody)),
        ['AA111', 'BB222'],
      );
      expect(
        await zips(
          const CardsQuery(destination: DeliveryDestination.bankBranch),
        ),
        ['CC333'],
      );
      expect(
        await zips(
          const CardsQuery(
            searchText: 'karim',
            custodyFilter: CustodyFilter.inCustody,
          ),
        ),
        isEmpty,
      );
    });

    test('limit is applied in SQL', () async {
      expect(await zips(const CardsQuery(limit: 2)), ['AA111', 'BB222']);
    });

    test('counts come from the database', () async {
      final counts = await repository.watchCounts().first;
      expect(counts.inCustody, 2);
      expect(counts.notInLatestFile, 1);
    });

    test('the list updates when data changes', () async {
      final lengths = repository
          .watchCards(const CardsQuery())
          .map((l) => l.length);
      final expectation = expectLater(lengths, emitsInOrder([3, 4]));
      await insertCard('EE555', name: 'New');
      await expectation;
    });
  });

  group('details and local data', () {
    test('local corrections never replace the company address', () async {
      final id = await insertCard('AA111', name: 'A', address: 'Company 1');
      await db
          .into(db.localAddresses)
          .insert(
            LocalAddressesCompanion.insert(
              cardId: id,
              kind: LocalAddressKind.corrected,
              address: 'Corrected 9',
            ),
          );
      await db
          .into(db.cardPhones)
          .insert(
            CardPhonesCompanion.insert(
              cardId: id,
              phone: '0100',
              source: PhoneSource.manual,
            ),
          );

      final details = await repository.watchCardDetails(id).first;
      final summary =
          (await repository.watchCards(const CardsQuery()).first).single;

      expect(details!.companyAddress, 'Company 1');
      expect(details.localAddresses.single.address, 'Corrected 9');
      expect(details.phones.single.phone, '0100');
      expect(summary.companyAddress, 'Company 1');
      expect(summary.localAddress, 'Corrected 9');
    });

    test('an unknown id yields null', () async {
      expect(await repository.watchCardDetails(999).first, isNull);
    });

    test('details without local data report none', () async {
      final id = await insertCard('AA111');
      final details = await repository.watchCardDetails(id).first;
      expect(details!.hasLocalData, isFalse);
    });

    test('updating the note touches nothing but the note', () async {
      final id = await insertCard('AA111', name: 'A', address: 'Company 1');
      final before = await (db.select(db.cards)).getSingle();

      await repository.updateLocalNotes(id, 'call after 5');
      final after = await (db.select(db.cards)).getSingle();

      expect(after.localNotes, 'call after 5');
      expect(after.companyAddressRaw, before.companyAddressRaw);
      expect(after.customerNameRaw, before.customerNameRaw);
      expect(after.sorResultRaw, before.sorResultRaw);
      expect(after.custodyStatus, before.custodyStatus);

      await repository.updateLocalNotes(id, null);
      expect((await db.select(db.cards).getSingle()).localNotes, isNull);
    });

    test(
      'resolving a missing card keeps or removes it without deleting data',
      () async {
        final id = await insertCard(
          'AA111',
          name: 'A',
          address: 'Company 1',
          status: CustodyStatus.notInLatestFile,
        );
        await db
            .into(db.cardPhones)
            .insert(
              CardPhonesCompanion.insert(
                cardId: id,
                phone: '0100',
                source: PhoneSource.manual,
              ),
            );

        await repository.resolveMissingCard(id, keepInApp: true);
        expect(
          (await db.select(db.cards).getSingle()).custodyStatus,
          CustodyStatus.notInLatestFile,
        );

        await repository.resolveMissingCard(id, keepInApp: false);
        final card = await db.select(db.cards).getSingle();
        expect(card.custodyStatus, CustodyStatus.removed);
        expect(card.customerNameRaw, 'A');
        expect(
          (await (db.select(
            db.cardPhones,
          )..where((phone) => phone.cardId.equals(id))).get()).single.phone,
          '0100',
        );
      },
    );
  });

  group('after Excel imports', () {
    test('notes survive re-imports and a missing card stays visible', () async {
      final importer = CardImportService(database: db);
      const header = ['ZIP5', 'NAME', 'ADDRESS', 'SorResult'];

      await importer.importFile(
        fileName: 'day1.xlsx',
        bytes: workbookBytes([
          header,
          ['AA111', 'Ahmed', 'Street 1', 'Under Delivery'],
          ['BB222', 'Mona', 'Street 2', 'Under Delivery'],
        ]),
      );
      final first = (await repository.watchCards(const CardsQuery()).first)
          .firstWhere((c) => c.zip5 == 'AA111');
      await repository.updateLocalNotes(first.id, 'my note');

      await importer.importFile(
        fileName: 'day2.xlsx',
        bytes: workbookBytes([
          header,
          ['AA111', 'Ahmed R.', 'Street 1', 'Under Delivery'],
          ['CC333', 'Karim', 'Street 3', 'Under Delivery'],
        ]),
      );

      final cards = await repository.watchCards(const CardsQuery()).first;
      final ahmed = cards.firstWhere((c) => c.zip5 == 'AA111');
      final mona = cards.firstWhere((c) => c.zip5 == 'BB222');
      final details = await repository.watchCardDetails(ahmed.id).first;

      expect(ahmed.customerName, 'Ahmed R.');
      expect(details!.localNotes, 'my note');
      expect(mona.custodyStatus, CustodyStatus.notInLatestFile);
      expect(mona.importedStatus, 'Under Delivery'); // official value untouched
      expect(cards, hasLength(3));
    });
  });
}
