import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/excel_import/data/excel_import_parser.dart';
import 'package:smart_runner/features/excel_import/domain/entities/import_commit_summary.dart';
import 'package:smart_runner/features/excel_import/domain/entities/import_preview.dart';
import 'package:smart_runner/features/excel_import/domain/repositories/card_import_repository.dart';

class CardImportService implements CardImportRepository {
  CardImportService({
    required AppDatabase database,
    ExcelImportParser parser = const ExcelImportParser(),
    String? currentRunnerCode,
    String? selectedSheetName,
  }) : _db = database,
       _parser = parser,
       _currentRunnerCode = currentRunnerCode == null
           ? null
           : normalizeRunnerCode(currentRunnerCode),
       _selectedSheetName = selectedSheetName;

  final AppDatabase _db;
  final ExcelImportParser _parser;
  String? _currentRunnerCode;
  String? _selectedSheetName;
  int? _headerRowNumber;
  Map<int, String?>? _manualMappings;

  void configureRunner(String? runnerCode) {
    _currentRunnerCode = runnerCode == null
        ? null
        : normalizeRunnerCode(runnerCode);
  }

  void selectSheet(String? sheetName) {
    _selectedSheetName = sheetName;
  }

  void configureMapping({
    int? headerRowNumber,
    Map<int, String?>? manualMappings,
  }) {
    _headerRowNumber = headerRowNumber;
    _manualMappings = manualMappings;
  }

  ImportPreview previewFile({
    required Uint8List bytes,
    required String fileName,
  }) {
    final parsed = _parser.parse(
      bytes: bytes,
      fileName: fileName,
      sheetName: _selectedSheetName,
      headerRowNumber: _headerRowNumber,
      manualMappings: _manualMappings,
    );
    final distinctRunners = <String>{};
    var missingRunnerRows = 0;
    var includedRows = 0;
    var excludedRows = 0;
    var invalidRows = 0;
    var duplicateRows = 0;

    for (final row in parsed.rows) {
      final runner = row.value('RUNNER');
      if (runner == null || runner.trim().isEmpty) {
        missingRunnerRows++;
      } else {
        distinctRunners.add(normalizeRunnerCode(runner));
      }
      if (row.isDuplicate) duplicateRows++;
      if (!row.isValid) invalidRows++;

      if (_currentRunnerCode == null) {
        continue;
      }
      if (runner != null && normalizeRunnerCode(runner) == _currentRunnerCode) {
        includedRows++;
      } else {
        excludedRows++;
      }
    }

    final needsConfirmation =
        _currentRunnerCode == null && distinctRunners.length == 1;
    final effectiveRunner =
        _currentRunnerCode ??
        (distinctRunners.length == 1 ? distinctRunners.single : null);

    var validRows = 0;
    if (effectiveRunner != null) {
      for (final row in parsed.rows) {
        final runner = row.value('RUNNER');
        if (runner != null &&
            normalizeRunnerCode(runner) == effectiveRunner &&
            row.isValid) {
          validRows++;
        }
      }
    }

    final mappingPreview = parsed.headerMappings
        .map(
          (mapping) => HeaderMappingPreview(
            originalHeader: mapping.originalHeader,
            location: mapping.location,
            canonicalField: mapping.canonicalField,
            kind: mapping.kind.name,
            confidence: mapping.confidence.name,
          ),
        )
        .toList(growable: false);
    final ambiguityPreview = parsed.ambiguousMappings
        .map(
          (mapping) => AmbiguousHeaderPreview(
            canonicalField: mapping.canonicalField,
            originalHeaders: mapping.columns
                .map((column) => column.originalHeader)
                .toList(growable: false),
          ),
        )
        .toList(growable: false);

    return ImportPreview(
      fileName: fileName,
      sheetName: parsed.sheetName,
      availableSheets: parsed.availableSheets,
      headerRowNumber: parsed.headerRowNumber,
      headerMappings: mappingPreview,
      ambiguousMappings: ambiguityPreview,
      totalSourceRows: parsed.rows.length,
      includedRows: includedRows,
      excludedRows: excludedRows,
      invalidRows: invalidRows,
      validRows: validRows,
      duplicateRows: duplicateRows,
      missingRunnerRows: missingRunnerRows,
      distinctRunnerCodes: distinctRunners.toList()..sort(),
      runnerCode: effectiveRunner,
      needsRunnerConfirmation: needsConfirmation,
    );
  }

  @override
  Future<ImportCommitSummary> importFile({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final preview = previewFile(bytes: bytes, fileName: fileName);
    if (!preview.canCommit) {
      throw ImportBlockedException(
        preview.needsRunnerConfirmation
            ? 'Current runner code must be confirmed.'
            : 'The import contains blocking mapping or validation issues.',
      );
    }
    final parsed = _parser.parse(
      bytes: bytes,
      fileName: fileName,
      sheetName: _selectedSheetName,
      headerRowNumber: _headerRowNumber,
      manualMappings: _manualMappings,
    );

    return _db.transaction(() async {
      final batchId = await _db
          .into(_db.importBatches)
          .insert(
            ImportBatchesCompanion.insert(
              sourceFileName: Value(fileName),
              sheetName: Value(parsed.sheetName),
              sheetKind: ImportSheetKind.cards,
              status: ImportBatchStatus.inProgress,
              columnMappingJson: Value(jsonEncode(parsed.columnMapping)),
            ),
          );

      var validRows = 0;
      var invalidRows = 0;
      var duplicateRows = 0;
      var newCards = 0;
      var changedCards = 0;
      var unchangedCards = 0;
      var excludedRows = 0;
      final importedZip5 = <String>{};

      for (final row in parsed.rows) {
        final runner = row.value('RUNNER');
        if (_currentRunnerCode == null ||
            runner == null ||
            normalizeRunnerCode(runner) != _currentRunnerCode) {
          excludedRows++;
          continue;
        }
        if (row.isDuplicate) duplicateRows++;
        row.isValid ? validRows++ : invalidRows++;

        final importRowId = await _db
            .into(_db.importRows)
            .insert(
              ImportRowsCompanion.insert(
                batchId: batchId,
                rowNumber: row.rowNumber,
                zip5Raw: Value(row.zip5Raw),
                normalizedZip5: Value(row.normalizedZip5),
                rawJson: row.rawJson,
                unknownColumnsJson: Value(row.unknownColumnsJson),
                isValid: row.isValid,
                issueCodesJson: Value(row.issueCodesJson),
                issueMessagesJson: Value(row.issueMessagesJson),
              ),
            );

        if (!row.isValid || row.normalizedZip5 == null) continue;
        importedZip5.add(row.normalizedZip5!);

        final existing =
            await (_db.select(_db.cards)..where(
                  (card) => card.normalizedZip5.equals(row.normalizedZip5!),
                ))
                .getSingleOrNull();

        if (existing == null) {
          final cardId = await _insertCard(row, batchId);
          newCards++;
          await _linkImportRow(importRowId, cardId);
          await _snapshot(row, batchId, importRowId, cardId);
          continue;
        }

        final hasCompanyChange = _hasCompanyChange(existing, row);
        if (hasCompanyChange ||
            existing.origin == CardOrigin.manual ||
            existing.custodyStatus == CustodyStatus.notInLatestFile) {
          await _updateCard(existing.id, row, batchId);
          changedCards++;
        } else {
          unchangedCards++;
        }

        await _linkImportRow(importRowId, existing.id);
        await _snapshot(row, batchId, importRowId, existing.id);
      }

      final missingCount = await _markCardsMissingFromLatestFile(
        importedZip5,
        _currentRunnerCode!,
      );

      await (_db.update(
        _db.importBatches,
      )..where((batch) => batch.id.equals(batchId))).write(
        ImportBatchesCompanion(
          status: const Value(ImportBatchStatus.completed),
          totalRows: Value(parsed.rows.length),
          validRows: Value(validRows),
          invalidRows: Value(invalidRows),
          duplicateRows: Value(duplicateRows),
          newCards: Value(newCards),
          changedCards: Value(changedCards),
          unchangedCards: Value(unchangedCards),
          notInLatestFile: Value(missingCount),
          completedAt: Value(DateTime.now()),
        ),
      );

      return ImportCommitSummary(
        batchId: batchId,
        totalRows: parsed.rows.length,
        validRows: validRows,
        invalidRows: invalidRows,
        duplicateRows: duplicateRows,
        newCards: newCards,
        changedCards: changedCards,
        unchangedCards: unchangedCards,
        notInLatestFile: missingCount,
        excludedRows: excludedRows,
        skippedRows: invalidRows,
        currentRunnerCode: _currentRunnerCode,
        sourceFileName: fileName,
        sheetName: parsed.sheetName,
      );
    });
  }

  Future<int> _insertCard(SourceCardRow row, int batchId) {
    return _db
        .into(_db.cards)
        .insert(
          CardsCompanion.insert(
            zip5Raw: row.zip5Raw!,
            normalizedZip5: row.normalizedZip5!,
            issueRaw: Value(row.value('ISSUE')),
            issueTextRaw: Value(row.value('ISSUETXT')),
            runnerRaw: Value(row.value('RUNNER')),
            customerNameRaw: Value(row.value('NAME')),
            companyAddressRaw: Value(row.value('ADDRESS')),
            sorResultRaw: Value(row.value('SorResult')),
            sorDateRaw: Value(row.value('SorDate')),
            sorDate: Value(row.sorDate),
            ccResultRaw: Value(row.value('CcResult')),
            ccAppRaw: Value(row.value('CcApp')),
            ccApp: Value(row.ccApp),
            issueTypeRaw: Value(row.value('IssueType')),
            receivingRaw: Value(row.value('Receiving')),
            receiving: Value(row.receiving),
            firstDayRaw: Value(row.value('FirstDay')),
            firstDay: Value(row.firstDay),
            finalRaw: Value(row.value('Final')),
            finalDate: Value(row.finalDate),
            finalGovRaw: Value(row.value('FinalGov')),
            finalGov: Value(row.finalGov),
            origin: CardOrigin.imported,
            itemKind: row.value('IssueType') == 'Statement'
                ? ItemKind.statement
                : ItemKind.card,
            custodyStatus: CustodyStatus.inCustody,
            custodyStartSource: const Value(CustodyStartSource.sorDate),
            lastImportBatchId: Value(batchId),
          ),
        );
  }

  Future<void> _updateCard(int cardId, SourceCardRow row, int batchId) {
    return (_db.update(
      _db.cards,
    )..where((card) => card.id.equals(cardId))).write(
      CardsCompanion(
        zip5Raw: Value(row.zip5Raw!),
        issueRaw: Value(row.value('ISSUE')),
        issueTextRaw: Value(row.value('ISSUETXT')),
        runnerRaw: Value(row.value('RUNNER')),
        customerNameRaw: Value(row.value('NAME')),
        sorResultRaw: Value(row.value('SorResult')),
        sorDateRaw: Value(row.value('SorDate')),
        sorDate: Value(row.sorDate),
        ccResultRaw: Value(row.value('CcResult')),
        ccAppRaw: Value(row.value('CcApp')),
        ccApp: Value(row.ccApp),
        issueTypeRaw: Value(row.value('IssueType')),
        receivingRaw: Value(row.value('Receiving')),
        receiving: Value(row.receiving),
        firstDayRaw: Value(row.value('FirstDay')),
        firstDay: Value(row.firstDay),
        finalRaw: Value(row.value('Final')),
        finalDate: Value(row.finalDate),
        finalGovRaw: Value(row.value('FinalGov')),
        finalGov: Value(row.finalGov),
        origin: const Value(CardOrigin.imported),
        custodyStatus: const Value(CustodyStatus.inCustody),
        custodyStartSource: const Value(CustodyStartSource.sorDate),
        lastImportBatchId: Value(batchId),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> _linkImportRow(int importRowId, int cardId) {
    return (_db.update(_db.importRows)
          ..where((row) => row.id.equals(importRowId)))
        .write(ImportRowsCompanion(cardId: Value(cardId)));
  }

  Future<void> _snapshot(
    SourceCardRow row,
    int batchId,
    int importRowId,
    int cardId,
  ) {
    return _db
        .into(_db.cardSourceSnapshots)
        .insert(
          CardSourceSnapshotsCompanion.insert(
            cardId: cardId,
            importBatchId: batchId,
            importRowId: importRowId,
            rawJson: row.rawJson,
            unknownColumnsJson: Value(row.unknownColumnsJson),
          ),
        );
  }

  Future<int> _markCardsMissingFromLatestFile(
    Set<String> importedZip5,
    String runnerCode,
  ) async {
    final allCards = await _db.select(_db.cards).get();
    var count = 0;

    for (final card in allCards) {
      if (importedZip5.contains(card.normalizedZip5)) continue;
      if (card.custodyStatus != CustodyStatus.inCustody) continue;
      if (card.origin == CardOrigin.manual) continue;
      if (card.runnerRaw == null ||
          normalizeRunnerCode(card.runnerRaw!) != runnerCode) {
        continue;
      }

      await (_db.update(
        _db.cards,
      )..where((row) => row.id.equals(card.id))).write(
        CardsCompanion(
          custodyStatus: const Value(CustodyStatus.notInLatestFile),
          updatedAt: Value(DateTime.now()),
        ),
      );
      count++;
    }

    return count;
  }

  bool _hasCompanyChange(Card existing, SourceCardRow row) {
    return existing.issueRaw != row.value('ISSUE') ||
        existing.issueTextRaw != row.value('ISSUETXT') ||
        existing.runnerRaw != row.value('RUNNER') ||
        existing.customerNameRaw != row.value('NAME') ||
        existing.sorResultRaw != row.value('SorResult') ||
        existing.sorDateRaw != row.value('SorDate') ||
        existing.ccResultRaw != row.value('CcResult') ||
        existing.ccAppRaw != row.value('CcApp') ||
        existing.issueTypeRaw != row.value('IssueType') ||
        existing.receivingRaw != row.value('Receiving') ||
        existing.firstDayRaw != row.value('FirstDay') ||
        existing.finalRaw != row.value('Final') ||
        existing.finalGovRaw != row.value('FinalGov');
  }
}

class ImportBlockedException implements Exception {
  const ImportBlockedException(this.message);

  final String message;

  @override
  String toString() => message;
}
