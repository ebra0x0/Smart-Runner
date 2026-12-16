import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/features/excel_import/data/card_import_service.dart';
import 'package:smart_runner/features/excel_import/domain/entities/import_commit_summary.dart';
import 'package:smart_runner/features/excel_import/domain/entities/import_preview.dart';

class ExcelImportPage extends StatefulWidget {
  const ExcelImportPage({super.key, this.importService});

  final CardImportService? importService;

  @override
  State<ExcelImportPage> createState() => _ExcelImportPageState();
}

class _ExcelImportPageState extends State<ExcelImportPage> {
  late final CardImportService _service =
      widget.importService ??
      (throw StateError(
        'CardImportService was not provided to ExcelImportPage.',
      ));

  Uint8List? _bytes;
  String? _fileName;
  ImportPreview? _preview;
  ImportCommitSummary? _summary;
  bool _parsing = false;
  bool _loadingFile = false;
  bool _importing = false;
  bool _confirmedInvalidRows = false;
  String? _error;
  String? _processingStage;
  int _generation = 0;
  bool _loadedInPage = false;
  final Map<String, TextEditingController> _headerControllers =
      <String, TextEditingController>{};
  final Map<String, String?> _headerErrors = <String, String?>{};
  final Map<String, bool> _headerDirty = <String, bool>{};
  final Map<String, int> _appliedHeaderRows = <String, int>{};
  Uint8List? _headerWorkbookBytes;
  String? _headerWorkbookName;
  Uint8List? _lastImportedBytes;
  String? _lastImportedFileName;
  ImportPreview? _lastImportedPreview;
  ImportCommitSummary? _lastImportedSummary;

  @override
  void dispose() {
    for (final controller in _headerControllers.values) {
      controller.dispose();
    }
    if (_loadedInPage) _service.clearWorkbookCache();
    super.dispose();
  }

  bool _bytesEqual(Uint8List? first, Uint8List second) {
    if (first == null || first.length != second.length) return false;
    for (var index = 0; index < first.length; index++) {
      if (first[index] != second[index]) return false;
    }
    return true;
  }

  void _synchronizeHeaderControllers(
    ImportPreview preview, {
    required bool newWorkbook,
  }) {
    if (!mounted) return;
    final currentSheets = preview.selectedSheetNames.toSet();
    for (final sheetName in _headerControllers.keys.toList()) {
      if (!currentSheets.contains(sheetName) || newWorkbook) {
        _headerControllers.remove(sheetName)?.dispose();
        _headerErrors.remove(sheetName);
        _headerDirty.remove(sheetName);
        _appliedHeaderRows.remove(sheetName);
      }
    }

    for (final sheet in preview.selectedSheets) {
      final rowNumber = (sheet.headerRowNumber ?? 0) + 1;
      _appliedHeaderRows[sheet.sheetName] = rowNumber;
      final controller = _headerControllers.putIfAbsent(
        sheet.sheetName,
        () => TextEditingController(),
      );
      if (newWorkbook ||
          !(_headerDirty[sheet.sheetName] ?? false) ||
          controller.text.isEmpty) {
        if (controller.text != rowNumber.toString()) {
          controller.text = rowNumber.toString();
        }
        _headerDirty[sheet.sheetName] = false;
      }
      if (newWorkbook) _headerErrors[sheet.sheetName] = null;
    }
  }

  void _markNewWorkbook(
    Uint8List bytes,
    String fileName,
    ImportPreview preview,
  ) {
    final isNew =
        _headerWorkbookName != fileName ||
        !_bytesEqual(_headerWorkbookBytes, bytes);
    setState(() {
      _headerWorkbookBytes = Uint8List.fromList(bytes);
      _headerWorkbookName = fileName;
      _synchronizeHeaderControllers(preview, newWorkbook: isNew);
    });
  }

  Future<void> _pickFile() async {
    if (_parsing || _importing) return;
    final generation = ++_generation;
    setState(() {
      _error = null;
      _summary = null;
      _preview = null;
      _confirmedInvalidRows = false;
      _bytes = null;
      _fileName = null;
      _processingStage = 'reading';
      _parsing = true;
      _loadingFile = true;
    });

    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['xlsx'],
    );
    if (!mounted || generation != _generation || result.isEmpty) {
      if (mounted && generation == _generation) {
        setState(() {
          _parsing = false;
          _loadingFile = false;
        });
      }
      return;
    }

    final bytes = await result.single.readAsBytes();
    if (!mounted || generation != _generation) return;

    if (_lastImportedSummary != null &&
        _lastImportedFileName == result.single.name &&
        _bytesEqual(_lastImportedBytes, bytes)) {
      setState(() {
        _bytes = bytes;
        _fileName = result.single.name;
        _preview = _lastImportedPreview;
        _summary = _lastImportedSummary;
        _confirmedInvalidRows = false;
        _processingStage = null;
        _loadingFile = false;
        _parsing = false;
      });
      if (_lastImportedPreview != null) {
        _markNewWorkbook(bytes, result.single.name, _lastImportedPreview!);
      }
      return;
    }

    setState(() {
      _bytes = bytes;
      _fileName = result.single.name;
      _processingStage = 'parsing';
    });

    try {
      await _service.loadWorkbook(bytes: bytes, fileName: result.single.name);
      if (!mounted || generation != _generation) return;
      _loadedInPage = true;
      final preview = await _service.buildPreview();
      if (!mounted || generation != _generation) return;
      setState(() {
        _preview = preview;
        _confirmedInvalidRows = false;
        _processingStage = null;
        _loadingFile = false;
      });
      _markNewWorkbook(bytes, result.single.name, preview);
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted && generation == _generation) {
        setState(() {
          _parsing = false;
          _loadingFile = false;
        });
      }
    }
  }

  Future<void> _refreshPreview() async {
    final generation = ++_generation;
    setState(() {
      _error = null;
      _confirmedInvalidRows = false;
      _parsing = true;
    });
    try {
      final preview = await _service.buildPreview();
      if (!mounted || generation != _generation) return;
      setState(() {
        _preview = preview;
        _confirmedInvalidRows = false;
        _synchronizeHeaderControllers(preview, newWorkbook: false);
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _parsing = false);
      }
    }
  }

  void _selectSheets(Set<String> names) {
    if (_parsing || _importing) return;
    _service.selectSheets(names);
    _refreshPreview();
  }

  TextEditingController _headerController(
    String sheetName,
    int oneBasedHeaderRow,
  ) {
    return _headerControllers.putIfAbsent(
      sheetName,
      () => TextEditingController(text: oneBasedHeaderRow.toString()),
    );
  }

  Future<void> _setHeaderRow(
    String sheetName,
    String text,
    int rowCount,
  ) async {
    if (_parsing || _importing) return;
    final l10n = context.l10n;
    final trimmed = text.trim();
    if (trimmed.isEmpty || !RegExp(r'^\d+$').hasMatch(trimmed)) {
      setState(() => _headerErrors[sheetName] = l10n.importHeaderRowInvalid);
      return;
    }
    final oneBased = int.tryParse(trimmed);
    if (oneBased == null || oneBased < 1 || oneBased > rowCount) {
      setState(() => _headerErrors[sheetName] = l10n.importHeaderRowOutOfRange);
      return;
    }
    final generation = ++_generation;
    setState(() {
      _headerErrors[sheetName] = null;
      _confirmedInvalidRows = false;
      _parsing = true;
      _error = null;
      _processingStage = 'parsing';
    });
    if (!_service.setHeaderRow(sheetName, oneBased - 1)) {
      if (mounted && generation == _generation) {
        setState(() {
          _headerErrors[sheetName] = l10n.importHeaderRowOutOfRange;
          _parsing = false;
        });
      }
      return;
    }
    try {
      final preview = await _service.buildPreview();
      if (!mounted || generation != _generation) return;
      setState(() {
        _preview = preview;
        _confirmedInvalidRows = false;
        _headerDirty[sheetName] = false;
        _appliedHeaderRows[sheetName] = oneBased;
        _headerControllers[sheetName]?.text = oneBased.toString();
        _processingStage = null;
        _parsing = false;
        _synchronizeHeaderControllers(preview, newWorkbook: false);
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = error.toString();
        _parsing = false;
        _processingStage = null;
      });
    }
  }

  void _setMapping(String sheetName, int location, String? canonical) {
    if (_parsing || _importing) return;
    ++_generation;
    _service.setManualMapping(sheetName, location, canonical);
    _refreshPreview();
  }

  Future<void> _commit() async {
    if (_importing ||
        _parsing ||
        _bytes == null ||
        _fileName == null ||
        _preview == null ||
        !_preview!.canCommit ||
        (_preview!.hasInvalidRows && !_confirmedInvalidRows)) {
      return;
    }
    setState(() {
      _importing = true;
      _error = null;
      _processingStage = 'saving';
    });
    try {
      final summary = await _service.importFile(
        bytes: _bytes!,
        fileName: _fileName!,
      );
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _processingStage = null;
        _lastImportedBytes = Uint8List.fromList(_bytes!);
        _lastImportedFileName = _fileName;
        _lastImportedPreview = _preview;
        _lastImportedSummary = summary;
      });
      _loadedInPage = false;
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.titleExcelImport)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _summary != null
            ? _SuccessView(summary: _summary!)
            : _buildWorkflow(context),
      ),
    );
  }

  Widget _buildWorkflow(BuildContext context) {
    final l10n = context.l10n;
    return ListView(
      children: [
        FilledButton.icon(
          onPressed: _parsing || _importing ? null : _pickFile,
          icon: const Icon(Icons.upload_file_outlined),
          label: Text(l10n.importSelectFile),
        ),
        if (_fileName != null) ...[
          const SizedBox(height: 12),
          Text('${l10n.importFile}: $_fileName'),
        ],
        if (_loadingFile || _importing) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 8),
          Text(
            _processingStage == 'saving'
                ? l10n.importProcessingSaving
                : _processingStage == 'reading'
                ? l10n.importProcessingReading
                : l10n.importProcessingParsing,
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        if (_preview != null) _buildPreview(context),
      ],
    );
  }

  Widget _buildPreview(BuildContext context) {
    final preview = _preview!;
    final l10n = context.l10n;
    final availableSheets = preview.availableSheets;
    final selectedNames = preview.selectedSheetNames.toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        if (availableSheets.length > 1) ...[
          Text(
            l10n.importSheetsTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final name in availableSheets)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: selectedNames.contains(name),
              onChanged:
                  selectedNames.length == 1 && selectedNames.contains(name)
                  ? null
                  : (value) {
                      final next = Set<String>.from(selectedNames);
                      if (value == true) {
                        next.add(name);
                      } else if (next.length > 1) {
                        next.remove(name);
                      }
                      _selectSheets(next);
                    },
              title: Text(name),
            ),
        ],
        const SizedBox(height: 12),
        Text(
          '${l10n.importCurrentRunner}: ${preview.runnerCode ?? l10n.importNotConfigured}',
        ),
        if (preview.requiresDistributorConfiguration) ...[
          const SizedBox(height: 8),
          Text(
            l10n.distributorCodeRequired,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 12),
        Text('${l10n.importIncludedRows}: ${preview.includedRows}'),
        Text('${l10n.importInvalidRows}: ${preview.invalidRows}'),
        Text('${l10n.importDuplicateRows}: ${preview.duplicateRows}'),
        if (preview.duplicateRows > 0 && preview.selectedSheets.length > 1) ...[
          const SizedBox(height: 8),
          Text(l10n.importSheetDuplicateNote),
        ],
        for (final sheet in preview.selectedSheets) ...[
          const SizedBox(height: 12),
          if (preview.selectedSheets.length > 1)
            Text(
              sheet.sheetName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          if (!sheet.hasRequiredMappings) ...[
            Text(
              l10n.importSheetMissingRequired,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          Text(
            sheet.headerRowManuallySelected
                ? l10n.importHeaderManual
                : sheet.headerRowDetected
                ? l10n.importHeaderDetected
                : l10n.importHeaderFallback,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _headerController(
                    sheet.sheetName,
                    (sheet.headerRowNumber ?? 0) + 1,
                  ),
                  keyboardType: TextInputType.number,
                  enabled: !_parsing && !_importing,
                  decoration: InputDecoration(
                    labelText: l10n.importHeaderRow,
                    errorText: _headerErrors[sheet.sheetName],
                  ),
                  onChanged: (_) => _headerDirty[sheet.sheetName] = true,
                  onSubmitted: (text) =>
                      _setHeaderRow(sheet.sheetName, text, sheet.rowCount),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _parsing || _importing
                    ? null
                    : () => _setHeaderRow(
                        sheet.sheetName,
                        _headerControllers[sheet.sheetName]?.text ?? '',
                        sheet.rowCount,
                      ),
                child: Text(l10n.importHeaderApply),
              ),
            ],
          ),
          ExpansionTile(
            initiallyExpanded: false,
            tilePadding: EdgeInsets.zero,
            title: Text(l10n.importHeaderMapping),
            children: [
              for (final mapping in sheet.headerMappings)
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${mapping.originalHeader.isEmpty ? '(empty)' : mapping.originalHeader} '
                            '→ ${mapping.canonicalField ?? l10n.importUnknown}',
                          ),
                          Text(
                            '${mapping.kind} / ${mapping.confidence}'
                            '${mapping.canonicalField == 'ZIP5' || mapping.canonicalField == 'RUNNER' ? ' / required' : ''}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: DropdownButton<String?>(
                        value: mapping.canonicalField,
                        hint: Text(l10n.importUnknown),
                        items: [
                          const DropdownMenuItem(
                            value: null,
                            child: Text('Unknown'),
                          ),
                          for (final field in const [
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
                          ])
                            DropdownMenuItem(value: field, child: Text(field)),
                        ],
                        onChanged: _parsing || _importing
                            ? null
                            : (value) => _setMapping(
                                sheet.sheetName,
                                mapping.location,
                                value,
                              ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
        if (preview.validationSummaries.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            l10n.importValidationDetails,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          for (final issue in preview.validationSummaries)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(switch (issue.category) {
                'missingOrInvalidZip5' => l10n.importIssueMissingInvalidZip5(
                  issue.count,
                ),
                'missingOrInvalidRunner' =>
                  l10n.importIssueMissingInvalidRunner(issue.count),
                'invalidDate' => l10n.importIssueInvalidDate(issue.count),
                'duplicateZip5' => l10n.importIssueDuplicate(issue.count),
                _ => l10n.importIssueGeneric(issue.count),
              }),
            ),
        ],
        if (preview.hasInvalidRows) ...[
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _confirmedInvalidRows,
            onChanged: _parsing || _importing
                ? null
                : (value) =>
                      setState(() => _confirmedInvalidRows = value ?? false),
            title: Text(l10n.importConfirmInvalidRows),
          ),
        ],
        const SizedBox(height: 12),
        FilledButton(
          onPressed:
              preview.canCommit &&
                  !_importing &&
                  !_parsing &&
                  (!preview.hasInvalidRows || _confirmedInvalidRows)
              ? _commit
              : null,
          child: Text(_importing ? l10n.importing : l10n.importCommit),
        ),
      ],
    );
  }
}

class _SuccessView extends StatelessWidget {
  const _SuccessView({required this.summary});

  final ImportCommitSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListView(
      children: [
        const Icon(Icons.check_circle_outline, size: 64),
        const SizedBox(height: 12),
        Text(
          l10n.importSuccess,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        Text('${l10n.importFile}: ${summary.sourceFileName ?? ''}'),
        Text('${l10n.importSheet}: ${summary.sheetName ?? ''}'),
        Text('${l10n.importCurrentRunner}: ${summary.currentRunnerCode ?? ''}'),
        Text('${l10n.importTotalRows}: ${summary.totalRows}'),
        Text('${l10n.importInvalidRows}: ${summary.skippedRows}'),
        Text('${l10n.importNewCards}: ${summary.newCards}'),
        Text('${l10n.importUpdatedCards}: ${summary.changedCards}'),
        Text('${l10n.importUnchangedCards}: ${summary.unchangedCards}'),
        Text('${l10n.importMissingCards}: ${summary.notInLatestFile}'),
      ],
    );
  }
}
