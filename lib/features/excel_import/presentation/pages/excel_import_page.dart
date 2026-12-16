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

  void _setHeaderRow(String sheetName, String text, int rowCount) {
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
    setState(() => _headerErrors[sheetName] = null);
    ++_generation;
    if (!_service.setHeaderRow(sheetName, oneBased - 1)) {
      setState(() => _headerErrors[sheetName] = l10n.importHeaderRowOutOfRange);
      return;
    }
    _refreshPreview();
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
            sheet.headerRowDetected
                ? l10n.importHeaderDetected
                : l10n.importHeaderFallback,
          ),
          TextField(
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
            onSubmitted: (text) =>
                _setHeaderRow(sheet.sheetName, text, sheet.rowCount),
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
