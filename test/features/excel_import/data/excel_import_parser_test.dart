import 'dart:typed_data';

import 'package:excel/excel.dart' as xlsx;
import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/app_database.dart'
    show AppDatabase, CardsCompanion, LocalAddressesCompanion;
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/excel_import/data/excel_import_parser.dart';
import 'package:smart_runner/features/excel_import/data/card_import_service.dart';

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
  const parser = ExcelImportParser();

  group('format gate', () {
    for (final name in ['test-db.csv', 'report.pdf', 'old.xls', 'no-ext']) {
      test('rejects $name', () {
        expect(
          () => parser.parse(fileName: name, bytes: Uint8List(0)),
          throwsA(isA<UnsupportedFileFormatException>()),
        );
      });
    }
  });

  test('normalizeZip5 trims outer whitespace and uppercases only', () {
    expect(normalizeZip5(' qb0iq '), 'QB0IQ');
    expect(normalizeZip5('\tNv6x4\n'), 'NV6X4');
    expect(normalizeZip5('AB 12'), 'AB 12');
  });

  test('reads a real xlsx by header names, not positions', () {
    final bytes = workbookBytes([
      ['NAME', 'ZIP5', 'SorDate', 'Receiving', 'Final', 'IssueType'],
      [
        'MAHMOUD MOHAMED HASSAN',
        ' qb0iq ',
        '03/12/2026 05:25',
        '01/12/2026',
        '14/01/2027',
        'Personal',
      ],
    ]);

    final result = parser.parse(fileName: 'test-db.xlsx', bytes: bytes);

    expect(result.rows, hasLength(1));
    final row = result.rows.single;
    expect(row.isValid, isTrue);
    expect(row.zip5Raw, ' qb0iq ');
    expect(row.normalizedZip5, 'QB0IQ');
    expect(row.value('NAME'), 'MAHMOUD MOHAMED HASSAN');
    expect(row.sorDate?.day, 3);
    expect(row.sorDate?.month, 12);
    expect(row.sorDate?.year, 2026);
    expect(row.sorDate?.hour, 5);
    expect(row.sorDate?.minute, 25);
    expect(row.receiving?.day, 1);
    expect(row.finalDate?.month, 1);
    expect(row.finalDate?.year, 2027);
    expect(result.columnMapping['ZIP5'], 'ZIP5');
  });

  test('marks duplicate normalized ZIP5 values inside one file', () {
    final bytes = workbookBytes([
      ['ZIP5', 'NAME'],
      ['QB0IQ', 'A'],
      [' qb0iq ', 'B'],
    ]);

    final result = parser.parse(fileName: 'test-db.xlsx', bytes: bytes);

    expect(result.rows, hasLength(2));
    for (final row in result.rows) {
      expect(row.issueCodes, contains(ImportIssueCode.duplicateZip5));
      expect(row.isValid, isFalse);
    }
  });

  test('keeps unknown columns as raw data', () {
    final bytes = workbookBytes([
      ['ZIP5', 'NEW_COLUMN'],
      ['QB0IQ', 'raw value'],
    ]);

    final result = parser.parse(fileName: 'test-db.xlsx', bytes: bytes);

    expect(result.rows.single.unknownColumns, {'NEW_COLUMN': 'raw value'});
  });

  test('reports invalid dates without guessing', () {
    final bytes = workbookBytes([
      ['ZIP5', 'Final'],
      ['QB0IQ', 'bad-date'],
    ]);

    final result = parser.parse(fileName: 'test-db.xlsx', bytes: bytes);

    expect(result.rows.single.finalDate, isNull);
    expect(
      result.rows.single.issueCodes,
      contains(ImportIssueCode.invalidDate),
    );
  });

  test('missing ZIP5 is stored as an issue, not dropped', () {
    final bytes = workbookBytes([
      ['ZIP5', 'NAME'],
      ['', 'No zip'],
    ]);

    final result = parser.parse(fileName: 'test-db.xlsx', bytes: bytes);

    expect(result.rows, hasLength(1));
    expect(
      result.rows.single.issueCodes,
      contains(ImportIssueCode.missingZip5),
    );
  });

  test('normalizes approved separators and aliases explicitly', () {
    expect(normalizeHeader('  First__-  Day  '), 'first day');
    expect(normalizeHeader('كود الموزع'), 'كود الموزع');
    expect(approvedEnglishAliases['Runner Code'], 'RUNNER');
    expect(approvedEnglishAliases['Sor Date'], 'SorDate');
    expect(approvedEnglishAliases['First Day'], 'FirstDay');
    expect(approvedArabicAliases['كود الموزع'], 'RUNNER');
  });

  test('maps approved aliases but keeps unknown headers unknown', () {
    final bytes = workbookBytes([
      ['ZIP5', 'Runner Code', 'رقم البطاقة'],
      ['QB0IQ', '00125', 'ignored duplicate meaning'],
    ]);

    final result = parser.parse(fileName: 'test-db.xlsx', bytes: bytes);

    expect(result.columnMapping['Runner Code'], 'RUNNER');
    expect(result.columnMapping['رقم البطاقة'], 'ZIP5');
    expect(
      result.ambiguousMappings.where(
        (mapping) => mapping.canonicalField == 'ZIP5',
      ),
      isNotEmpty,
    );
  });

  test('detects headers below introductory rows', () {
    final bytes = workbookBytes([
      ['Daily card snapshot'],
      [],
      ['NAME', 'ZIP5', 'RUNNER'],
      ['A Customer', 'QB0IQ', '00125'],
    ]);

    final result = parser.parse(fileName: 'test-db.xlsx', bytes: bytes);

    expect(result.headerRowNumber, 1);
    expect(result.rows, hasLength(1));
    expect(result.rows.single.normalizedZip5, 'QB0IQ');
  });

  test(
    'runner preview filters other runners and confirms leading zeros',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final service = CardImportService(database: database);
      final bytes = workbookBytes([
        ['ZIP5', 'RUNNER', 'NAME'],
        ['QB0IQ', '00125', 'Included'],
        ['AB12C', '00126', 'Excluded'],
        ['NV6X4', '00125', 'Included two'],
      ]);

      final preview = service.previewFile(
        fileName: 'runners.xlsx',
        bytes: bytes,
      );

      expect(preview.distinctRunnerCodes, ['00125', '00126']);
      expect(preview.runnerCode, isNull);
      expect(preview.needsRunnerConfirmation, isFalse);

      service.configureRunner('00125');
      final configured = service.previewFile(
        fileName: 'runners.xlsx',
        bytes: bytes,
      );
      expect(configured.includedRows, 2);
      expect(configured.excludedRows, 1);
    },
  );

  test(
    'single runner file requests explicit confirmation when runner is not configured',
    () {
      final bytes = workbookBytes([
        ['ZIP5', 'RUNNER', 'NAME'],
        ['QB0IQ', '00125', 'Included'],
      ]);
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final service = CardImportService(database: database);

      final preview = service.previewFile(
        fileName: 'runner.xlsx',
        bytes: bytes,
      );

      expect(preview.runnerCode, '00125');
      expect(preview.needsRunnerConfirmation, isTrue);
    },
  );

  test('repeat import is idempotent and preserves local card data', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final service = CardImportService(
      database: database,
      currentRunnerCode: '00125',
    );
    final bytes = workbookBytes([
      ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
      ['QB0IQ', '00125', 'Customer', 'Original address'],
    ]);

    final first = await service.importFile(
      fileName: 'cards.xlsx',
      bytes: bytes,
    );
    expect(first.newCards, 1);

    final card = await database.cardsDao.findByZip5('QB0IQ');
    expect(card, isNotNull);
    await (database.update(database.cards)
          ..where((row) => row.id.equals(card!.id)))
        .write(const CardsCompanion(localNotes: Value('Keep this note')));

    await database
        .into(database.localAddresses)
        .insert(
          LocalAddressesCompanion.insert(
            cardId: card!.id,
            kind: LocalAddressKind.corrected,
            address: 'Locally corrected address',
          ),
        );

    final second = await service.importFile(
      fileName: 'cards.xlsx',
      bytes: bytes,
    );
    expect(second.newCards, 0);

    final preserved = await database.cardsDao.findByZip5('QB0IQ');
    expect(preserved!.localNotes, 'Keep this note');
    expect(preserved.companyAddressRaw, 'Original address');
  });
}
