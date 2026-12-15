import 'package:smart_runner/features/excel_import/data/excel_import_parser.dart';

class ImportScopeResult {
  const ImportScopeResult({
    required this.scopeRunner,
    required this.inScopeRows,
    required this.emptyRunnerRows,
    required this.outOfScopeRows,
    required this.duplicateRows,
    required this.validRows,
    required this.invalidRows,
    required this.duplicateRowsCount,
    required this.missingRunnerRows,
    required this.includedRows,
    required this.excludedRows,
  });

  final String? scopeRunner;
  final List<SourceCardRow> inScopeRows;
  final List<SourceCardRow> emptyRunnerRows;
  final List<SourceCardRow> outOfScopeRows;
  final Set<SourceCardRow> duplicateRows;
  final int validRows;
  final int invalidRows;
  final int duplicateRowsCount;
  final int missingRunnerRows;
  final int includedRows;
  final int excludedRows;
}

ImportScopeResult computeImportScope({
  required List<SourceCardRow> rows,
  required String? configuredRunner,
  required int totalRows,
}) {
  final distinctRunners = <String>{};
  var missingRunnerRows = 0;
  for (final row in rows) {
    final runner = row.value('RUNNER');
    if (runner == null || runner.trim().isEmpty) {
      missingRunnerRows++;
    } else {
      distinctRunners.add(normalizeRunnerCode(runner));
    }
  }

  final scopeRunner =
      configuredRunner ??
      (distinctRunners.length == 1 ? distinctRunners.single : null);
  if (scopeRunner == null) {
    return ImportScopeResult(
      scopeRunner: null,
      inScopeRows: const [],
      emptyRunnerRows: const [],
      outOfScopeRows: rows,
      duplicateRows: const <SourceCardRow>{},
      validRows: 0,
      invalidRows: 0,
      duplicateRowsCount: 0,
      missingRunnerRows: missingRunnerRows,
      includedRows: 0,
      excludedRows: 0,
    );
  }

  final inScope = <SourceCardRow>[];
  final emptyRunnerRows = <SourceCardRow>[];
  final outOfScope = <SourceCardRow>[];
  var excludedRows = 0;
  for (final row in rows) {
    final runner = row.value('RUNNER');
    if (runner == null || runner.trim().isEmpty) {
      excludedRows++;
      emptyRunnerRows.add(row);
    } else if (normalizeRunnerCode(runner) == scopeRunner) {
      inScope.add(row);
    } else {
      outOfScope.add(row);
      excludedRows++;
    }
  }

  final zipCounts = <String, int>{};
  for (final row in inScope) {
    final zip = row.normalizedZip5;
    if (zip != null && zip.isNotEmpty) {
      zipCounts.update(zip, (count) => count + 1, ifAbsent: () => 1);
    }
  }
  final duplicateRows = <SourceCardRow>{};
  for (final row in inScope) {
    final zip = row.normalizedZip5;
    if (zip != null && (zipCounts[zip] ?? 0) > 1) {
      duplicateRows.add(row);
    }
  }

  var validRows = 0;
  var invalidRows = 0;
  for (final row in inScope) {
    if (row.isValid && !duplicateRows.contains(row)) {
      validRows++;
    } else {
      invalidRows++;
    }
  }
  for (final row in rows) {
    final runner = row.value('RUNNER');
    if (runner == null || runner.trim().isEmpty) {
      invalidRows++;
    }
  }

  return ImportScopeResult(
    scopeRunner: scopeRunner,
    inScopeRows: inScope,
    emptyRunnerRows: emptyRunnerRows,
    outOfScopeRows: outOfScope,
    duplicateRows: duplicateRows,
    validRows: validRows,
    invalidRows: invalidRows,
    duplicateRowsCount: duplicateRows.length,
    missingRunnerRows: missingRunnerRows,
    includedRows: inScope.length,
    excludedRows: excludedRows,
  );
}
