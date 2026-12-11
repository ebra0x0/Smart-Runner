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
  final _runnerController = TextEditingController();
  final Map<int, String?> _manualMappings = {};
  bool _parsing = false;
  bool _importing = false;
  bool _confirmedInvalidRows = false;
  String? _error;

  @override
  void dispose() {
    _runnerController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    setState(() {
      _error = null;
      _summary = null;
      _preview = null;
    });
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['xlsx'],
    );
    if (!mounted || result.isEmpty) return;
    final bytes = await result.single.readAsBytes();
    if (!mounted) return;

    setState(() {
      _bytes = bytes;
      _fileName = result.single.name;
      _parsing = true;
    });
    try {
      final preview = _service.previewFile(
        bytes: _bytes!,
        fileName: _fileName!,
      );
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _manualMappings.clear();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _parsing = false);
    }
  }

  void _selectSheet(String sheetName) {
    _service.selectSheet(sheetName);
    _refreshPreview();
  }

  void _refreshPreview() {
    if (_bytes == null || _fileName == null) return;
    setState(() => _parsing = true);
    try {
      _service.configureMapping(
        manualMappings: _manualMappings.isEmpty ? null : _manualMappings,
      );
      final preview = _service.previewFile(
        bytes: _bytes!,
        fileName: _fileName!,
      );
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _confirmedInvalidRows = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _parsing = false);
    }
  }

  void _setMapping(int location, String? canonical) {
    _manualMappings[location] = canonical;
    _refreshPreview();
  }

  void _confirmRunner() {
    final code = _runnerController.text.trim();
    if (code.isEmpty) return;
    _service.configureRunner(code);
    _refreshPreview();
  }

  Future<void> _commit() async {
    if (_importing ||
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
    });
    try {
      final summary = await _service.importFile(
        bytes: _bytes!,
        fileName: _fileName!,
      );
      if (!mounted) return;
      setState(() => _summary = summary);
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
          onPressed: _parsing ? null : _pickFile,
          icon: const Icon(Icons.upload_file_outlined),
          label: Text(l10n.importSelectFile),
        ),
        if (_fileName != null) ...[
          const SizedBox(height: 12),
          Text('${l10n.importFile}: $_fileName'),
        ],
        if (_parsing) const LinearProgressIndicator(),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        if (preview.availableSheets.length > 1)
          DropdownButtonFormField<String>(
            initialValue: preview.sheetName,
            decoration: InputDecoration(labelText: l10n.importSheet),
            items: preview.availableSheets
                .map((name) => DropdownMenuItem(value: name, child: Text(name)))
                .toList(),
            onChanged: (value) {
              if (value != null) _selectSheet(value);
            },
          ),
        const SizedBox(height: 12),
        Text(
          '${l10n.importCurrentRunner}: ${preview.runnerCode ?? l10n.importNotConfigured}',
        ),
        if (preview.needsRunnerConfirmation || preview.runnerCode == null) ...[
          TextField(
            controller: _runnerController,
            decoration: InputDecoration(labelText: l10n.importCurrentRunner),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _confirmRunner,
            child: Text(l10n.importConfirmRunner),
          ),
        ],
        const SizedBox(height: 12),
        Text('${l10n.importTotalRows}: ${preview.totalSourceRows}'),
        Text('${l10n.importIncludedRows}: ${preview.includedRows}'),
        Text('${l10n.importExcludedRows}: ${preview.excludedRows}'),
        Text('${l10n.importValidRows}: ${preview.validRows}'),
        Text('${l10n.importInvalidRows}: ${preview.invalidRows}'),
        Text('${l10n.importDuplicateRows}: ${preview.duplicateRows}'),
        Text(
          '${l10n.importDistinctRunners}: ${preview.distinctRunnerCodes.join(', ')}',
        ),
        if (preview.headerMappings.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            l10n.importHeaderMapping,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final mapping in preview.headerMappings)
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
                    onChanged: (value) => _setMapping(mapping.location, value),
                  ),
                ),
              ],
            ),
        ],
        if (preview.hasInvalidRows) ...[
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _confirmedInvalidRows,
            onChanged: (value) =>
                setState(() => _confirmedInvalidRows = value ?? false),
            title: Text(l10n.importConfirmInvalidRows),
          ),
        ],
        const SizedBox(height: 12),
        FilledButton(
          onPressed:
              preview.canCommit &&
                  !_importing &&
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
        Text('${l10n.importValidRows}: ${summary.validRows}'),
        Text('${l10n.importExcludedRows}: ${summary.excludedRows}'),
        Text('${l10n.importInvalidRows}: ${summary.skippedRows}'),
        Text('${l10n.importNewCards}: ${summary.newCards}'),
        Text('${l10n.importUpdatedCards}: ${summary.changedCards}'),
        Text('${l10n.importUnchangedCards}: ${summary.unchangedCards}'),
        Text('${l10n.importMissingCards}: ${summary.notInLatestFile}'),
      ],
    );
  }
}
