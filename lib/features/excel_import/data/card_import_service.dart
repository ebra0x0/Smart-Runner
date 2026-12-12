import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/logging/app_logger.dart';
import 'package:smart_runner/features/excel_import/data/excel_import_parser.dart';
import 'package:smart_runner/features/excel_import/domain/entities/import_commit_summary.dart';
import 'package:smart_runner/features/excel_import/domain/entities/import_preview.dart';
import 'package:smart_runner/features/excel_import/domain/repositories/card_import_repository.dart';
import 'package:smart_runner/features/settings/domain/repositories/app_settings_repository.dart';
import 'package:smart_runner/core/settings/distributor_codes.dart';

class _ExcelParseRequest {
  const _ExcelParseRequest({
    required this.bytes,
    required this.fileName,
    required this.sheetName,
    required this.headerRowNumber,
    required this.manualMappings,
  });

  final Uint8List bytes;
  final String fileName;
  final String? sheetName;
  final int? headerRowNumber;
  final Map<int, String?>? manualMappings;
}

ImportParseResult _parseExcelInIsolate(_ExcelParseRequest request) {
  return const ExcelImportParser().parse(
    bytes: request.bytes,
    fileName: request.fileName,
    sheetName: request.sheetName,
    headerRowNumber: request.headerRowNumber,
    manualMappings: request.manualMappings,
  );
}

class CardImportService implements CardImportRepository {
  CardImportService({
    required AppDatabase database,
    AppLogger? logger,
    String? currentRunnerCode,
    String? selectedSheetName,
    AppSettingsRepository? settingsRepository,
  }) : _db = database,
       _logger = logger,
       _currentRunnerCode = currentRunnerCode == null
           ? null
           : (isValidDistributorCode(normalizeRunnerCode(currentRunnerCode))
                 ? normalizeRunnerCode(currentRunnerCode)
                 : null),
       _selectedSheetName = selectedSheetName,
       _settingsRepository = settingsRepository;

  final AppDatabase _db;
  final AppLogger? _logger;
  final AppSettingsRepository? _settingsRepository;
  String? _currentRunnerCode;
  String? _selectedSheetName;
  int? _headerRowNumber;
  Map<int, String?>? _manualMappings;
  String? _lastParsedCacheKey;
  ImportParseResult? _lastParsed;

  Future<void> _resolveConfiguredRunner() async {
    if (_settingsRepository == null) return;
    final configured = await _settingsRepository.loadDistributorCode();
    if (configured == null) {
      _currentRunnerCode = null;
      return;
    }
    final normalized = normalizeRunnerCode(configured);
    _currentRunnerCode = isValidDistributorCode(normalized) ? normalized : null;
  }

  void configureRunner(String? runnerCode) {
    final normalized = runnerCode == null
        ? null
        : normalizeRunnerCode(runnerCode);
    _currentRunnerCode = isValidDistributorCode(normalized) ? normalized : null;
  }

  void selectSheet(String? sheetName) {
    if (_selectedSheetName == sheetName) return;
    _selectedSheetName = sheetName;
    _headerRowNumber = null;
    _manualMappings = null;
    _invalidateParsedCache();
  }

  void configureMapping({
    int? headerRowNumber,
    Map<int, String?>? manualMappings,
  }) {
    _headerRowNumber = headerRowNumber;
    _manualMappings = manualMappings;
    _invalidateParsedCache();
  }

  void _invalidateParsedCache() {
    _lastParsedCacheKey = null;
    _lastParsed = null;
  }

  String _parsedCacheKey({required String fileName, required Uint8List bytes}) {
    final mappings = _manualMappings == null
        ? ''
        : _manualMappings!.entries
              .map((entry) => '${entry.key}:${entry.value ?? ''}')
              .join('|');
    return '${fileName.length}:${_selectedSheetName ?? ''}:'
        '${_headerRowNumber?.toString() ?? ''}:$mappings:${identityHashCode(bytes)}';
  }

  Future<ImportPreview> previewFile({
    required Uint8List bytes,
    required String fileName,
  }) async {
    await _resolveConfiguredRunner();
    final request = _ExcelParseRequest(
      bytes: bytes,
      fileName: fileName,
      sheetName: _selectedSheetName,
      headerRowNumber: _headerRowNumber,
      manualMappings: _manualMappings,
    );
    final cacheKey = _parsedCacheKey(fileName: fileName, bytes: bytes);
    final parsed = cacheKey == _lastParsedCacheKey && _lastParsed != null
        ? _lastParsed!
        : await compute(_parseExcelInIsolate, request);
    _lastParsedCacheKey = cacheKey;
    _lastParsed = parsed;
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

    final effectiveRunner = _currentRunnerCode;
    final requiresDistributorConfiguration = effectiveRunner == null;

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
      needsRunnerConfirmation: false,
      requiresDistributorConfiguration: requiresDistributorConfiguration,
    );
  }

  @override
  Future<ImportCommitSummary> importFile({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final preview = await previewFile(bytes: bytes, fileName: fileName);
    if (!preview.canCommit) {
      throw ImportBlockedException(
        preview.requiresDistributorConfiguration
            ? 'Distributor code must be configured in Settings before importing.'
            : 'The import contains blocking mapping or validation issues.',
      );
    }
    final request = _ExcelParseRequest(
      bytes: bytes,
      fileName: fileName,
      sheetName: _selectedSheetName,
      headerRowNumber: _headerRowNumber,
      manualMappings: _manualMappings,
    );
    final cacheKey = _parsedCacheKey(fileName: fileName, bytes: bytes);
    final parsed = cacheKey == _lastParsedCacheKey && _lastParsed != null
        ? _lastParsed!
        : await compute(_parseExcelInIsolate, request);

    final transaction = _db.transaction(() async {
      final batchId = await _db
          .into(_db.importBatches)
          .insert(
            ImportBatchesCompanion.insert(
              sourceFileName: Value(fileName),
              sheetName: Value(parsed.sheetName),
              runnerCode: Value(_currentRunnerCode),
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
      final presentZip5 = <String>{};

      for (final row in parsed.rows) {
        final runner = row.value('RUNNER');
        if (_currentRunnerCode == null ||
            runner == null ||
            normalizeRunnerCode(runner) != _currentRunnerCode) {
          excludedRows++;
          continue;
        }
        final normalizedZip5 = row.normalizedZip5;
        if (normalizedZip5 != null && _isValidZip5(normalizedZip5)) {
          presentZip5.add(normalizedZip5);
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

        if (!row.isValid || normalizedZip5 == null) {
          if (normalizedZip5 != null && _isValidZip5(normalizedZip5)) {
            final matched =
                await (_db.select(_db.cards)..where(
                      (card) => card.normalizedZip5.equals(normalizedZip5),
                    ))
                    .getSingleOrNull();
            if (matched != null) {
              await _linkImportRow(importRowId, matched.id);
              await _recordCardSeen(matched, batchId);
            }
          }
          continue;
        }

        final existing =
            await (_db.select(_db.cards)
                  ..where((card) => card.normalizedZip5.equals(normalizedZip5)))
                .getSingleOrNull();

        if (existing == null) {
          final cardId = await _insertCard(row, batchId);
          newCards++;
          await _linkImportRow(importRowId, cardId);
          await _snapshot(row, batchId, importRowId, cardId);
          continue;
        }

        final hasCompanyChange = _hasCompanyChange(existing, row);
        final wasMissing =
            existing.isMissingFromLatestSnapshot ||
            existing.custodyStatus == CustodyStatus.notInLatestFile;
        await _updateCard(existing, row, batchId);
        if (hasCompanyChange ||
            existing.origin == CardOrigin.manual ||
            wasMissing) {
          changedCards++;
        } else {
          unchangedCards++;
        }

        await _linkImportRow(importRowId, existing.id);
        await _snapshot(row, batchId, importRowId, existing.id);
      }

      final missingCount = await _markCardsMissingFromLatestFile(
        presentZip5,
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
    return transaction.catchError((Object error, StackTrace stackTrace) {
      _logger?.error(
        'Excel import transaction failed',
        error: error,
        stackTrace: stackTrace,
      );
      Error.throwWithStackTrace(error, stackTrace);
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
            isMissingFromLatestSnapshot: const Value(false),
            custodyStartSource: const Value(CustodyStartSource.sorDate),
            lastImportBatchId: Value(batchId),
          ),
        );
  }

  Future<void> _updateCard(
    Card existing,
    SourceCardRow row,
    int batchId,
  ) async {
    final companion = CardsCompanion(
      zip5Raw: Value(row.zip5Raw!),
      issueRaw: _nullableRawUpdate(existing.issueRaw, row.value('ISSUE')),
      issueTextRaw: _nullableRawUpdate(
        existing.issueTextRaw,
        row.value('ISSUETXT'),
      ),
      companyAddressRaw:
          existing.companyAddressRaw == null && row.value('ADDRESS') != null
          ? Value(row.value('ADDRESS'))
          : const Value.absent(),
      runnerRaw: _nullableRawUpdate(existing.runnerRaw, row.value('RUNNER')),
      customerNameRaw: _nullableRawUpdate(
        existing.customerNameRaw,
        row.value('NAME'),
      ),
      sorResultRaw: _nullableRawUpdate(
        existing.sorResultRaw,
        row.value('SorResult'),
      ),
      sorDateRaw: _nullableRawUpdate(existing.sorDateRaw, row.value('SorDate')),
      sorDate: _nullableDateUpdate(existing.sorDate, row.sorDate),
      ccResultRaw: _nullableRawUpdate(
        existing.ccResultRaw,
        row.value('CcResult'),
      ),
      ccAppRaw: _nullableRawUpdate(existing.ccAppRaw, row.value('CcApp')),
      ccApp: _nullableDateUpdate(existing.ccApp, row.ccApp),
      issueTypeRaw: _nullableRawUpdate(
        existing.issueTypeRaw,
        row.value('IssueType'),
      ),
      receivingRaw: _nullableRawUpdate(
        existing.receivingRaw,
        row.value('Receiving'),
      ),
      receiving: _nullableDateUpdate(existing.receiving, row.receiving),
      firstDayRaw: _nullableRawUpdate(
        existing.firstDayRaw,
        row.value('FirstDay'),
      ),
      firstDay: _nullableDateUpdate(existing.firstDay, row.firstDay),
      finalRaw: _nullableRawUpdate(existing.finalRaw, row.value('Final')),
      finalDate: _nullableDateUpdate(existing.finalDate, row.finalDate),
      finalGovRaw: _nullableRawUpdate(
        existing.finalGovRaw,
        row.value('FinalGov'),
      ),
      finalGov: _nullableDateUpdate(existing.finalGov, row.finalGov),
      origin: existing.origin == CardOrigin.manual
          ? const Value(CardOrigin.imported)
          : const Value.absent(),
      custodyStatus: existing.custodyStatus == CustodyStatus.notInLatestFile
          ? const Value(CustodyStatus.inCustody)
          : const Value.absent(),
      custodyStartSource: existing.origin == CardOrigin.manual
          ? const Value(CustodyStartSource.sorDate)
          : const Value.absent(),
      isMissingFromLatestSnapshot: const Value(false),
      lastImportBatchId: Value(batchId),
      updatedAt: Value(DateTime.now()),
    );

    await (_db.update(
      _db.cards,
    )..where((card) => card.id.equals(existing.id))).write(companion);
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
    Set<String> presentZip5,
    String runnerCode,
  ) async {
    final activeCards =
        await (_db.select(_db.cards)..where(
              (card) =>
                  card.origin.equalsValue(CardOrigin.imported) &
                  card.custodyStatus.isInValues([
                    CustodyStatus.inCustody,
                    CustodyStatus.notInLatestFile,
                  ]),
            ))
            .get();
    var count = 0;

    for (final card in activeCards) {
      if (card.runnerRaw == null ||
          normalizeRunnerCode(card.runnerRaw!) != runnerCode) {
        continue;
      }
      final isMissing = !presentZip5.contains(card.normalizedZip5);
      if (card.isMissingFromLatestSnapshot != isMissing ||
          card.custodyStatus == CustodyStatus.notInLatestFile) {
        await (_db.update(
          _db.cards,
        )..where((row) => row.id.equals(card.id))).write(
          CardsCompanion(
            custodyStatus: card.custodyStatus == CustodyStatus.notInLatestFile
                ? const Value(CustodyStatus.inCustody)
                : const Value.absent(),
            isMissingFromLatestSnapshot: Value(isMissing),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
      if (isMissing) count++;
    }

    return count;
  }

  bool _isValidZip5(String value) => RegExp(r'^[A-Z0-9]{5}$').hasMatch(value);

  Future<void> _recordCardSeen(Card existing, int batchId) async {
    if (existing.lastImportBatchId == batchId &&
        !existing.isMissingFromLatestSnapshot &&
        existing.custodyStatus != CustodyStatus.notInLatestFile) {
      return;
    }
    await (_db.update(
      _db.cards,
    )..where((card) => card.id.equals(existing.id))).write(
      CardsCompanion(
        custodyStatus: existing.custodyStatus == CustodyStatus.notInLatestFile
            ? const Value(CustodyStatus.inCustody)
            : const Value.absent(),
        isMissingFromLatestSnapshot: const Value(false),
        lastImportBatchId: Value(batchId),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Value<String?> _nullableRawUpdate(String? existing, String? incoming) {
    if (incoming == null) return const Value.absent();
    if (existing == incoming) return const Value.absent();
    return Value(incoming);
  }

  Value<DateTime?> _nullableDateUpdate(DateTime? existing, DateTime? incoming) {
    if (incoming == null) return const Value.absent();
    if (existing == incoming) return const Value.absent();
    return Value(incoming);
  }

  bool _hasCompanyChange(Card existing, SourceCardRow row) {
    final incomingIssue = row.value('ISSUE');
    final incomingIssueText = row.value('ISSUETXT');
    final incomingAddress = row.value('ADDRESS');
    final incomingRunner = row.value('RUNNER');
    final incomingName = row.value('NAME');
    final incomingSorResult = row.value('SorResult');
    final incomingSorDate = row.value('SorDate');
    final incomingCcResult = row.value('CcResult');
    final incomingCcApp = row.value('CcApp');
    final incomingIssueType = row.value('IssueType');
    final incomingReceiving = row.value('Receiving');
    final incomingFirstDay = row.value('FirstDay');
    final incomingFinal = row.value('Final');
    final incomingFinalGov = row.value('FinalGov');

    return (incomingIssue != null && existing.issueRaw != incomingIssue) ||
        (incomingIssueText != null &&
            existing.issueTextRaw != incomingIssueText) ||
        (existing.companyAddressRaw == null && incomingAddress != null) ||
        (incomingRunner != null && existing.runnerRaw != incomingRunner) ||
        (incomingName != null && existing.customerNameRaw != incomingName) ||
        (incomingSorResult != null &&
            existing.sorResultRaw != incomingSorResult) ||
        (incomingSorDate != null && existing.sorDateRaw != incomingSorDate) ||
        (incomingCcResult != null &&
            existing.ccResultRaw != incomingCcResult) ||
        (incomingCcApp != null && existing.ccAppRaw != incomingCcApp) ||
        (incomingIssueType != null &&
            existing.issueTypeRaw != incomingIssueType) ||
        (incomingReceiving != null &&
            existing.receivingRaw != incomingReceiving) ||
        (incomingFirstDay != null &&
            existing.firstDayRaw != incomingFirstDay) ||
        (incomingFinal != null && existing.finalRaw != incomingFinal) ||
        (incomingFinalGov != null && existing.finalGovRaw != incomingFinalGov);
  }
}

class ImportBlockedException implements Exception {
  const ImportBlockedException(this.message);

  final String message;

  @override
  String toString() => message;
}
