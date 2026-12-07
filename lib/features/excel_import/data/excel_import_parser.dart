import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart' as xlsx;
import 'package:smart_runner/core/database/enums/database_enums.dart';

const expectedImportColumns = <String>{
  'ZIP5',
  'ISSUE',
  'ISSUETXT',
  'RUNNER',
  'NAME',
  'ADDRESS',
  'SorResult',
  'SorDate',
  'CcResult',
  'CcApp',
  'IssueType',
  'Receiving',
  'FirstDay',
  'Final',
  'FinalGov',
};

String normalizeZip5(String raw) => raw.trim().toUpperCase();

class ImportParseResult {
  const ImportParseResult({
    required this.rows,
    required this.sheetName,
    required this.columnMapping,
  });

  final List<SourceCardRow> rows;
  final String? sheetName;
  final Map<String, String> columnMapping;
}

class SourceCardRow {
  SourceCardRow({
    required this.rowNumber,
    required this.raw,
    required this.unknownColumns,
  }) {
    final rawZip = value('ZIP5');
    zip5Raw = rawZip;
    normalizedZip5 = rawZip == null ? null : normalizeZip5(rawZip);

    if (rawZip == null || rawZip.trim().isEmpty) {
      addIssue(ImportIssueCode.missingZip5, 'Missing ZIP5');
    }

    sorDate = _parseWallClock(value('SorDate'), 'SorDate');
    ccApp = _parseDateOnly(value('CcApp'), 'CcApp');
    receiving = _parseDateOnly(value('Receiving'), 'Receiving');
    firstDay = _parseDateOnly(value('FirstDay'), 'FirstDay');
    finalDate = _parseDateOnly(value('Final'), 'Final');
    finalGov = _parseDateOnly(value('FinalGov'), 'FinalGov');
  }

  final int rowNumber;
  final Map<String, String> raw;
  final Map<String, String> unknownColumns;
  final List<ImportIssueCode> issueCodes = [];
  final List<String> issueMessages = [];

  late final String? zip5Raw;
  late final String? normalizedZip5;
  late final DateTime? sorDate;
  late final DateTime? ccApp;
  late final DateTime? receiving;
  late final DateTime? firstDay;
  late final DateTime? finalDate;
  late final DateTime? finalGov;

  String? value(String key) {
    final rawValue = raw[key];
    if (rawValue == null) return null;
    return rawValue.trim().isEmpty ? null : rawValue;
  }

  bool get isDuplicate => issueCodes.contains(ImportIssueCode.duplicateZip5);
  bool get isValid => issueCodes.isEmpty;

  void addIssue(ImportIssueCode code, String message) {
    if (!issueCodes.contains(code)) issueCodes.add(code);
    issueMessages.add(message);
  }

  DateTime? _parseDateOnly(String? rawValue, String field) {
    if (rawValue == null || rawValue.trim().isEmpty) return null;
    final clean = rawValue.trim();
    final parts = clean.split('/');
    if (parts.length != 3) {
      addIssue(ImportIssueCode.invalidDate, 'Invalid $field date: $clean');
      return null;
    }
    try {
      return DateTime.utc(
        int.parse(parts[2]),
        int.parse(parts[1]),
        int.parse(parts[0]),
      );
    } catch (_) {
      addIssue(ImportIssueCode.invalidDate, 'Invalid $field date: $clean');
      return null;
    }
  }

  DateTime? _parseWallClock(String? rawValue, String field) {
    if (rawValue == null || rawValue.trim().isEmpty) return null;
    final clean = rawValue.trim();
    final parts = clean.split(RegExp(r'\s+'));
    final date = _parseDateOnly(parts.first, field);
    if (date == null) return null;
    if (parts.length == 1) return date;

    final timeParts = parts[1].split(':');
    if (timeParts.length < 2 || timeParts.length > 3) {
      addIssue(ImportIssueCode.invalidDate, 'Invalid $field time: $clean');
      return null;
    }
    try {
      var hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);
      final second = timeParts.length == 3 ? int.parse(timeParts[2]) : 0;
      if (parts.length >= 3) {
        final marker = parts[2].toLowerCase();
        if (marker == 'pm' && hour < 12) hour += 12;
        if (marker == 'am' && hour == 12) hour = 0;
      }
      return DateTime.utc(
        date.year,
        date.month,
        date.day,
        hour,
        minute,
        second,
      );
    } catch (_) {
      addIssue(ImportIssueCode.invalidDate, 'Invalid $field time: $clean');
      return null;
    }
  }

  String get rawJson => jsonEncode(raw);
  String get unknownColumnsJson => jsonEncode(unknownColumns);
  String get issueCodesJson =>
      jsonEncode(issueCodes.map((code) => code.name).toList());
  String get issueMessagesJson => jsonEncode(issueMessages);
}

class ExcelImportParser {
  const ExcelImportParser();

  ImportParseResult parse({
    required Uint8List bytes,
    required String fileName,
  }) {
    final lowerName = fileName.trim().toLowerCase();
    if (!lowerName.endsWith('.xlsx')) {
      throw UnsupportedFileFormatException(fileName);
    }

    final table = _readWorkbook(bytes);
    return _parseTable(rows: table.rows, sheetName: table.sheetName);
  }

  _RawTable _readWorkbook(Uint8List bytes) {
    final workbook = xlsx.Excel.decodeBytes(bytes);
    if (workbook.tables.isEmpty) {
      return const _RawTable(sheetName: null, rows: []);
    }

    final defaultSheet = workbook.getDefaultSheet();
    final sheetName = defaultSheet ?? workbook.tables.keys.first;
    final sheet = workbook.tables[sheetName]!;
    final rows = sheet.rows
        .map((row) => row.map((cell) => _cellToRawText(cell?.value)).toList())
        .toList();

    return _RawTable(sheetName: sheetName, rows: rows);
  }

  String _cellToRawText(xlsx.CellValue? value) {
    if (value == null) return '';
    return switch (value) {
      xlsx.TextCellValue() => _flattenSpan(value.value),
      xlsx.FormulaCellValue() => value.formula,
      xlsx.IntCellValue() => value.value.toString(),
      xlsx.DoubleCellValue() => value.value.toString(),
      xlsx.BoolCellValue() => value.value.toString(),
      xlsx.DateCellValue() =>
        '${_two(value.day)}/${_two(value.month)}/${value.year}',
      xlsx.DateTimeCellValue() =>
        '${_two(value.day)}/${_two(value.month)}/${value.year} '
            '${_two(value.hour)}:${_two(value.minute)}',
      xlsx.TimeCellValue() =>
        '${_two(value.hour)}:${_two(value.minute)}:${_two(value.second)}',
    };
  }

  String _two(int value) => value.toString().padLeft(2, '0');

  String _flattenSpan(xlsx.TextSpan? span) {
    if (span == null) return '';
    final buffer = StringBuffer(span.text ?? '');
    for (final child in span.children ?? const <xlsx.TextSpan>[]) {
      buffer.write(_flattenSpan(child));
    }
    return buffer.toString();
  }

  ImportParseResult _parseTable({
    required List<List<String>> rows,
    required String? sheetName,
  }) {
    if (rows.isEmpty) {
      return ImportParseResult(
        rows: const [],
        sheetName: sheetName,
        columnMapping: const {},
      );
    }

    final header = rows.first.map((value) => value.trim()).toList();
    final mapping = _buildMapping(header);
    final parsed = <SourceCardRow>[];

    for (var index = 1; index < rows.length; index++) {
      final row = rows[index];
      if (row.every((cell) => cell.trim().isEmpty)) continue;

      final raw = <String, String>{};
      final unknown = <String, String>{};

      for (var columnIndex = 0; columnIndex < header.length; columnIndex++) {
        final sourceHeader = header[columnIndex];
        final value = columnIndex < row.length ? row[columnIndex] : '';
        final canonical = mapping[sourceHeader];

        if (canonical == null) {
          if (sourceHeader.isNotEmpty) unknown[sourceHeader] = value;
        } else {
          raw[canonical] = value;
        }
      }

      parsed.add(
        SourceCardRow(rowNumber: index + 1, raw: raw, unknownColumns: unknown),
      );
    }

    _markDuplicates(parsed);

    return ImportParseResult(
      rows: parsed,
      sheetName: sheetName,
      columnMapping: mapping,
    );
  }

  Map<String, String> _buildMapping(List<String> header) {
    final canonicalByLower = {
      for (final column in expectedImportColumns) column.toLowerCase(): column,
    };

    return {
      for (final column in header)
        if (canonicalByLower.containsKey(column.trim().toLowerCase()))
          column: canonicalByLower[column.trim().toLowerCase()]!,
    };
  }

  void _markDuplicates(List<SourceCardRow> rows) {
    final seen = <String, List<SourceCardRow>>{};
    for (final row in rows) {
      final zip = row.normalizedZip5;
      if (zip == null || zip.isEmpty) continue;
      seen.putIfAbsent(zip, () => []).add(row);
    }

    for (final entry in seen.entries) {
      if (entry.value.length < 2) continue;
      for (final row in entry.value) {
        row.addIssue(
          ImportIssueCode.duplicateZip5,
          'Duplicate ZIP5 ${entry.key} in imported file',
        );
      }
    }
  }
}

class _RawTable {
  const _RawTable({required this.sheetName, required this.rows});

  final String? sheetName;
  final List<List<String>> rows;
}

class UnsupportedFileFormatException implements Exception {
  const UnsupportedFileFormatException(this.fileName);

  final String fileName;

  @override
  String toString() =>
      'UnsupportedFileFormatException: "$fileName" is not a supported Excel '
      'file. Only .xlsx files are accepted.';
}
