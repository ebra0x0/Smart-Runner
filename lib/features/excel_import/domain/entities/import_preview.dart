class HeaderMappingPreview {
  const HeaderMappingPreview({
    required this.originalHeader,
    required this.location,
    required this.canonicalField,
    required this.kind,
    required this.confidence,
  });

  final String originalHeader;
  final int location;
  final String? canonicalField;
  final String kind;
  final String confidence;
}

class AmbiguousHeaderPreview {
  const AmbiguousHeaderPreview({
    required this.canonicalField,
    required this.originalHeaders,
  });

  final String canonicalField;
  final List<String> originalHeaders;
}

class SheetPreview {
  const SheetPreview({
    required this.sheetName,
    required this.headerRowNumber,
    required this.headerMappings,
    required this.ambiguousMappings,
  });

  final String sheetName;
  final int? headerRowNumber;
  final List<HeaderMappingPreview> headerMappings;
  final List<AmbiguousHeaderPreview> ambiguousMappings;

  bool get hasRequiredMappings =>
      !ambiguousMappings.any(
        (mapping) =>
            mapping.canonicalField == 'ZIP5' ||
            mapping.canonicalField == 'RUNNER',
      ) &&
      headerMappings.any(
        (mapping) =>
            mapping.canonicalField == 'ZIP5' && mapping.kind != 'unknown',
      ) &&
      headerMappings.any(
        (mapping) =>
            mapping.canonicalField == 'RUNNER' && mapping.kind != 'unknown',
      );
}

class ImportPreview {
  const ImportPreview({
    required this.fileName,
    required this.availableSheets,
    required this.selectedSheetNames,
    required this.selectedSheets,
    required this.totalSourceRows,
    required this.includedRows,
    required this.excludedRows,
    required this.invalidRows,
    required this.validRows,
    required this.duplicateRows,
    required this.missingRunnerRows,
    required this.distinctRunnerCodes,
    required this.runnerCode,
    required this.needsRunnerConfirmation,
    this.requiresDistributorConfiguration = false,
  });

  final String fileName;
  final List<String> availableSheets;
  final List<String> selectedSheetNames;
  final List<SheetPreview> selectedSheets;
  final int totalSourceRows;
  final int includedRows;
  final int excludedRows;
  final int invalidRows;
  final int validRows;
  final int duplicateRows;
  final int missingRunnerRows;
  final List<String> distinctRunnerCodes;
  final String? runnerCode;
  final bool needsRunnerConfirmation;
  final bool requiresDistributorConfiguration;

  bool get canCommit =>
      runnerCode != null &&
      !requiresDistributorConfiguration &&
      !needsRunnerConfirmation &&
      selectedSheets.isNotEmpty &&
      selectedSheets.every((sheet) => sheet.hasRequiredMappings);

  bool get hasInvalidRows => invalidRows > 0;
  bool get hasAmbiguities =>
      selectedSheets.any((sheet) => sheet.ambiguousMappings.isNotEmpty);

  String? get sheetName =>
      selectedSheetNames.length == 1 ? selectedSheetNames.single : null;

  List<HeaderMappingPreview> get headerMappings =>
      selectedSheets.isEmpty ? const [] : selectedSheets.first.headerMappings;
}
