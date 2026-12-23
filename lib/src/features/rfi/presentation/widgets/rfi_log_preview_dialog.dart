import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/app/config/app_config_controller.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_log_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_validation_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/rfi_log_print.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_log_report.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_report.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_log_links.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_stored_file.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_content_loader.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_validation_history_table.dart';
import 'package:url_launcher/url_launcher.dart';

class RfiLogPreviewDialog extends ConsumerStatefulWidget {
  const RfiLogPreviewDialog({
    super.key,
    required this.id,
    this.longRfiId,
    this.validationId,
  });

  final int id;
  final String? longRfiId;
  final String? validationId;

  @override
  ConsumerState<RfiLogPreviewDialog> createState() =>
      _RfiLogPreviewDialogState();
}

class _RfiLogPreviewDialogState extends ConsumerState<RfiLogPreviewDialog> {
  RfiLogReport? _report;
  Object? _error;
  bool _loading = true;
  bool _printing = false;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      RfiLogReport report = await ref
          .read(rfiLogRemoteDataSourceProvider)
          .fetchReport(widget.id);
      report = await _withValidationAttachments(report);
      if (!mounted) {
        return;
      }
      setState(() {
        _report = report;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  /// Prefer attachments already on the log report. Fetch the validation
  /// report only when the log payload has no per-row files and the log row
  /// already carries both ids.
  Future<RfiLogReport> _withValidationAttachments(RfiLogReport report) async {
    if (!report.lacksValidationAttachments) {
      return report;
    }
    final String longRfiId = (widget.longRfiId ?? '').trim().isNotEmpty
        ? widget.longRfiId!.trim()
        : widget.id.toString();
    final String validationId = (widget.validationId ?? '').trim();
    if (validationId.isEmpty) {
      return report;
    }
    try {
      final RfiValidationReport validation = await ref
          .read(rfiValidationRemoteDataSourceProvider)
          .fetchReportDetail(longRfiId: longRfiId, validationId: validationId);
      return report.copyWith(
        materialDetails: report.materialDetails.isEmpty
            ? validation.materialDetails
            : report.materialDetails,
        validationList: mergeRfiValidationHistory(
          report.validationList,
          validation.validationList,
        ),
      );
    } on Object {
      return report;
    }
  }

  Future<void> _print() async {
    final RfiLogReport? report = _report;
    if (report == null || _printing) {
      return;
    }
    setState(() => _printing = true);
    try {
      final RfiLogRemoteDataSource source = ref.read(
        rfiLogRemoteDataSourceProvider,
      );
      final Uint8List? logo = await source.loadLogo(
        ref.read(appConfigProvider).baseUrl,
      );
      final Uint8List bytes = await buildRfiLogPdf(
        report: report,
        logoBytes: logo,
      );
      if (!mounted) {
        return;
      }
      if (!RfiStoredFile.looksLikePdf(bytes)) {
        await AppDialog.show(
          context,
          variant: AppDialogVariant.error,
          title: 'Print failed',
          message: 'Unable to open the print sheet. Please try again.',
        );
        return;
      }
      final String name = report.details.rfiId.trim().isEmpty
          ? 'RFI_Report.pdf'
          : 'RFI_Report_${report.details.rfiId}.pdf';
      await presentRfiLogPdf(bytes: bytes, fileName: name);
    } on Object {
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Print failed',
        message: 'Unable to open the print sheet. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _printing = false);
      }
    }
  }

  Future<void> _openStored(String path) async {
    if (RfiStoredFile.isHttpUrl(path)) {
      final Uri? uri = Uri.tryParse(path.trim());
      if (uri == null) {
        await _fileUnavailable();
        return;
      }
      try {
        final bool opened = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (!opened && mounted) {
          await _fileUnavailable();
        }
      } on Object {
        if (mounted) {
          await _fileUnavailable();
        }
      }
      return;
    }
    try {
      final Uint8List bytes = await ref
          .read(rfiLogRemoteDataSourceProvider)
          .previewFile(path);
      if (!mounted) {
        return;
      }
      await _presentBytes(bytes, fileName: RfiStoredFile.fileName(path));
    } on Object {
      if (mounted) {
        await _fileUnavailable();
      }
    }
  }

  Future<void> _openAttachment(RfiValidationAttachment attachment) async {
    final String fileName = attachment.fileName.trim();
    if (fileName.isEmpty) {
      await _fileUnavailable();
      return;
    }
    if (fileName.contains('/') || fileName.contains('\\')) {
      await _openStored(fileName);
      return;
    }
    try {
      final Uint8List bytes = await ref
          .read(rfiLogRemoteDataSourceProvider)
          .previewNamedFile(fileName: fileName);
      if (!mounted) {
        return;
      }
      await _presentBytes(bytes, fileName: RfiStoredFile.fileName(fileName));
    } on Object {
      if (mounted) {
        await _fileUnavailable();
      }
    }
  }

  Future<void> _presentBytes(
    Uint8List bytes, {
    required String fileName,
  }) async {
    if (RfiStoredFile.looksLikeImage(bytes)) {
      await showDialog<void>(
        context: context,
        builder: (BuildContext dialogContext) {
          return Dialog(
            child: InteractiveViewer(
              child: Image.memory(
                bytes,
                errorBuilder: (_, _, _) => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('This file is not available yet.'),
                ),
              ),
            ),
          );
        },
      );
      return;
    }
    if (RfiStoredFile.looksLikePdf(bytes)) {
      await presentRfiLogPdf(bytes: bytes, fileName: fileName);
      return;
    }
    await _fileUnavailable();
  }

  Future<void> _fileUnavailable() {
    return AppDialog.show(
      context,
      variant: AppDialogVariant.info,
      title: 'File unavailable',
      message: 'This file is not available yet.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('RFI Details Preview'),
          leading: IconButton(
            tooltip: 'Close',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            RfiContentLoader(loading: _loading),
            Expanded(child: _body(context)),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      OutlinedButton(
                        style: const ButtonStyle(
                          minimumSize: WidgetStatePropertyAll<Size>(
                            Size(88, 44),
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Close'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: const ButtonStyle(
                          minimumSize: WidgetStatePropertyAll<Size>(
                            Size(88, 44),
                          ),
                        ),
                        onPressed: _report == null || _printing ? null : _print,
                        child: _printing
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onPrimary,
                                ),
                              )
                            : const Text('Print'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_error != null && _report == null) {
      final String message = _error is DioException
          ? userFriendlyErrorMessage(_error! as DioException)
          : 'Unable to load this preview.';
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    final RfiLogReport? report = _report;
    if (report == null) {
      return const SizedBox.expand();
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: _content(context, report),
    );
  }

  List<Widget> _content(BuildContext context, RfiLogReport report) {
    final RfiLogReportDetails details = report.details;
    return <Widget>[
      Text(
        'Request For Inspection (RFI)',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
          color: AppTheme.brandAccentOnSurface(Theme.of(context).brightness),
        ),
      ),
      const SizedBox(height: 12),
      _field('Client', RfiLogLinks.clientName),
      _field(
        'RFI Status',
        rfiLogDialogText(details.statusText),
        emphasize: details.statusText.isNotEmpty,
        valueColor: _statusColor(details.statusText),
      ),
      _field(
        'Authority Engineer',
        rfiLogDialogText(
          details.engineerAuthority,
          empty: RfiLogLinks.dialogMissing,
        ),
      ),
      _field('RFI ID', rfiLogDialogText(details.rfiId)),
      _field('RFI Raised Date', rfiLogDialogText(details.dateOfCreation)),
      _field('Project', rfiLogDialogText(details.project)),
      _field('Contract', rfiLogDialogText(details.contract)),
      _field('Contract ID', rfiLogDialogText(details.contractId)),
      _field('Structure Type', rfiLogDialogText(details.structureType)),
      _field('Structure', rfiLogDialogText(details.structure)),
      _field('Component', rfiLogDialogText(details.component)),
      _field('Element', rfiLogDialogText(details.element)),
      _field('Activity', rfiLogDialogText(details.activity)),
      _field('RFI Description', rfiLogDialogText(details.rfiDescription)),
      if (details.workLocationDetailsLine.isNotEmpty)
        _field(
          'Structure Type/Structure/Component/Element/Chainage From/Chainage To/Layer/Rfi-Description',
          rfiLogDialogText(details.workLocationDetailsLine),
        ),
      _field('RFI Category', rfiLogDialogText(details.rfiCategory)),
      _field('Type of RFI', rfiLogDialogText(details.typeOfRfi)),
      _field('Enclosures', rfiLogDialogText(details.enclosures)),
      _field(
        'Contractor',
        rfiLogDialogText(details.contractor, empty: RfiLogLinks.dialogMissing),
      ),
      _field(
        "Contractor's Representative",
        rfiLogDialogText(details.contractorRepresentative),
      ),
      _field(
        'Client Representative',
        rfiLogDialogText(
          details.clientRepresentative,
          empty: RfiLogLinks.dialogMissing,
        ),
      ),
      _field(
        'Chainage',
        rfiLogDialogText(
          details.chainageText,
          empty: RfiLogLinks.dialogMissing,
        ),
      ),
      if (details.chainageFrom.isNotEmpty)
        _field('Chainage From', rfiLogDialogText(details.chainageFrom)),
      if (details.chainageTo.isNotEmpty)
        _field('Chainage To', rfiLogDialogText(details.chainageTo)),
      if (details.layer.isNotEmpty)
        _field('Layer', rfiLogDialogText(details.layer)),
      for (final (String label, String value) in details.earthworkDetailPairs)
        _field(label, rfiLogDialogText(value)),
      _field(
        'Proposed Inspection Date',
        rfiLogDialogText(details.proposedDateOfInspection),
      ),
      _field('Proposed Time', rfiLogDialogText(details.proposedInspectionTime)),
      _field(
        'Contractor Inspected Date',
        rfiLogDialogText(details.conInspDate),
      ),
      _field(
        'Contractor Inspection Time',
        rfiLogDialogText(details.conInspTime),
      ),
      _field(
        'Client Inspection Date',
        rfiLogDialogText(
          details.enggInspDate,
          empty: RfiLogLinks.dialogMissing,
        ),
      ),
      _field('Description', rfiLogDialogText(details.descriptionByContractor)),
      _field('Contractor Location', rfiLogDialogText(details.conLocation)),
      _field('Client Location', rfiLogDialogText(details.clientLocation)),
      _field('Inspection Test Type', rfiLogDialogText(details.typeOfTest)),
      _field('Inspection Status', rfiLogDialogText(details.testStatus)),
      _field('DyHod', rfiLogDialogText(details.dyHodUserName)),
      _field('RFI Raised By', rfiLogDialogText(details.rfiRaisedBy)),
      _field('RFI Inspected By', rfiLogDialogText(details.rfiInspectedBy)),
      _field('RFI Verified By', rfiLogDialogText(details.rfiVerifiedBy)),
      _field(
        'Contractor Inspection Comment',
        rfiLogDialogText(details.conInspComment),
      ),
      _field(
        'Engineer Inspection Comment',
        rfiLogDialogText(details.enggInspComment),
      ),
      if (details.clearActualsRejectedReason.isNotEmpty)
        _field(
          'Reason for Clearing RFI from Activity',
          details.clearActualsRejectedReason,
        ),
      if (details.clearActualsRejectedUserName.isNotEmpty)
        _field(
          'Cleared from Activity By',
          details.clearActualsRejectedUserName,
        ),
      if (report.workDetails.isNotEmpty) ...<Widget>[
        const SizedBox(height: 8),
        _banner('Work Details'),
        _hTable(
          const <String>[
            'Activity Name',
            'Unit',
            'Scope',
            'Completed Till Date',
            'Inspection Quantity',
          ],
          <List<String>>[
            for (final RfiLogWorkDetail row in report.workDetails)
              <String>[
                rfiLogDialogText(row.activityName),
                rfiLogDialogText(row.unit),
                rfiLogDialogText(row.scope),
                rfiLogDialogText(row.completedTillDate),
                rfiLogDialogText(row.inspectionQuantity),
              ],
          ],
        ),
      ],
      if (report.materialDetails.isNotEmpty) ...<Widget>[
        const SizedBox(height: 12),
        _banner('Material Details'),
        _hTable(
          const <String>['Material', 'Inspection Quantity'],
          <List<String>>[
            for (final RfiValidationMaterialDetail row
                in report.materialDetails)
              <String>[
                rfiLogDialogText(row.material),
                rfiLogDialogText(row.inspectionQuantity),
              ],
          ],
        ),
      ],
      if (report.measurements.isNotEmpty) ...<Widget>[
        const SizedBox(height: 12),
        _banner('Measurement Details'),
        _hTable(
          const <String>[
            'Component',
            'Element',
            'Activity',
            'Description',
            'Type',
            'Units',
            'Length',
            'Breadth',
            'Height',
            'Weight',
            'Count',
            'Total Quantity',
          ],
          <List<String>>[
            for (final RfiLogMeasurement row in report.measurements)
              <String>[
                rfiLogDialogText(row.component),
                rfiLogDialogText(row.element),
                rfiLogDialogText(row.activityName),
                rfiLogDialogText(row.description),
                rfiLogDialogText(row.measurementType),
                rfiLogDialogText(row.units),
                rfiLogDialogText(row.length),
                rfiLogDialogText(row.breadth),
                rfiLogDialogText(row.height),
                rfiLogDialogText(row.weight),
                rfiLogDialogText(row.count),
                rfiLogDialogText(row.totalQty),
              ],
          ],
        ),
      ],
      const SizedBox(height: 12),
      if (report.checklistItems.isEmpty)
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text('No checklist items found.', textAlign: TextAlign.center),
        )
      else
        for (final RfiLogChecklistGroup group
            in report.checklistGroups) ...<Widget>[
          _banner(
            group.enclosureName.trim().isEmpty
                ? rfiLogDialogText(
                    group.rfiDescription.isEmpty
                        ? details.rfiDescription
                        : group.rfiDescription,
                  )
                : group.enclosureName,
          ),
          _field(
            'RFI Description',
            rfiLogDialogText(
              group.rfiDescription.isEmpty
                  ? details.rfiDescription
                  : group.rfiDescription,
            ),
          ),
          if (group.gradeOfConcrete.trim().isNotEmpty)
            _field('Grade Of Concrete', group.gradeOfConcrete.trim()),
          _hTable(
            const <String>[
              'ID',
              'Description',
              'Contractor Status',
              'AE Status',
              'Contractor Remarks',
              'AE Remarks',
            ],
            <List<String>>[
              for (int index = 0; index < group.items.length; index++)
                <String>[
                  '${index + 1}',
                  rfiLogDialogText(group.items[index].checklistDescription),
                  rfiLogDialogText(group.items[index].conStatus),
                  rfiLogDialogText(group.items[index].aeStatus),
                  rfiLogDialogText(group.items[index].contractorRemark),
                  rfiLogDialogText(group.items[index].aeRemark),
                ],
            ],
          ),
          const SizedBox(height: 12),
        ],
      const SizedBox(height: 12),
      _banner('RFI Validation Details'),
      if (report.validationList.isEmpty)
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text('No validation history found.'),
        )
      else
        RfiValidationHistoryTable(
          rows: report.validationList,
          headers: rfiLogValidationHistoryHeaders,
          format: (String value) => rfiLogDialogText(value),
          headingColor: AppTheme.brandPrimary,
          siteImagesViewOnly: true,
          showFileDescriptions: true,
        ),
      if (report.validationList.isEmpty &&
          (details.validationStatus.isNotEmpty ||
              details.remarks.isNotEmpty ||
              details.validationComments.isNotEmpty)) ...<Widget>[
        const SizedBox(height: 12),
        _banner('Validation Status & Remarks'),
        _field('Status', rfiLogDialogText(details.validationStatus)),
        _field('Remarks', rfiLogDialogText(details.remarks)),
        _field('Comment', rfiLogDialogText(details.validationComments)),
      ],
      const SizedBox(height: 8),
      _banner('Contractor Inspection'),
      ..._inspectionPhotos(
        selfieLabel: 'Contractor Selfie',
        selfies: details.contractorSelfiePaths,
        siteImages: details.imagesUploadedByContractor,
      ),
      const SizedBox(height: 8),
      _banner('Client Inspection'),
      ..._inspectionPhotos(
        selfieLabel: 'Inspector Selfie',
        selfies: details.clientSelfiePaths,
        siteImages: details.imagesUploadedByClient,
      ),
      const SizedBox(height: 12),
      if (report.enclosures.isEmpty && report.enclosurePaths.isEmpty)
        const Text('No enclosures uploaded.')
      else ...<Widget>[
        Text(
          'Enclosures Uploaded',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppTheme.brandAccentOnSurface(Theme.of(context).brightness),
          ),
        ),
        if (report.enclosures.isNotEmpty)
          for (final RfiValidationEnclosureFile enclosure
              in report.enclosures) ...<Widget>[
            const SizedBox(height: 8),
            _field(
              'RFI Description',
              rfiLogDialogText(enclosure.rfiDescription),
            ),
            _field('Enclosure', rfiLogDialogText(enclosure.enclosureName)),
            _storedLine(
              label: RfiStoredFile.fileName(enclosure.file),
              path: enclosure.file,
            ),
          ]
        else
          for (final String path in report.enclosurePaths)
            _storedLine(label: RfiStoredFile.fileName(path), path: path),
      ],
      if (details.conSupportFiles.isNotEmpty)
        ..._supportDocs(
          context,
          'Support Docs Uploaded By Contractor',
          details.conSupportFiles,
        ),
      if (details.enggSupportFiles.isNotEmpty)
        ..._supportDocs(
          context,
          'Support Docs Uploaded By Engineer',
          details.enggSupportFiles,
        ),
      if (report.attachments.isNotEmpty) ...<Widget>[
        const SizedBox(height: 12),
        Text(
          'Attached Documents',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        for (final RfiValidationAttachment attachment
            in report.attachments) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            'Description: ${rfiLogDialogText(attachment.description)}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          _attachmentLine(attachment),
        ],
      ],
      const SizedBox(height: 16),
      const Text(
        'Test Report Uploaded By Contractor',
        textAlign: TextAlign.center,
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      if (details.testSiteDocumentsContractor.isEmpty)
        const SizedBox.shrink()
      else if (RfiStoredFile.isWindowsPath(details.testSiteDocumentsContractor))
        _storedLine(
          label: RfiStoredFile.fileName(details.testSiteDocumentsContractor),
          path: details.testSiteDocumentsContractor,
        )
      else
        _storedLine(
          label: RfiStoredFile.isHttpUrl(details.testSiteDocumentsContractor)
              ? details.testSiteDocumentsContractor
              : RfiStoredFile.fileName(details.testSiteDocumentsContractor),
          path: details.testSiteDocumentsContractor,
        ),
    ];
  }

  Color? _statusColor(String statusText) {
    final String upper = statusText.trim().toUpperCase();
    if (upper.isEmpty) {
      return null;
    }
    if (upper == 'REJECTED (ACTUALS CLEARED)' ||
        upper == 'REJECTED' ||
        upper == 'DELETED') {
      return const Color(0xFFDC2626);
    }
    if (upper == 'REOPENED') {
      return const Color(0xFFEA580C);
    }
    return const Color(0xFF198754);
  }

  Widget _field(
    String label,
    String value, {
    bool emphasize = false,
    Color? valueColor,
  }) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: palette.mutedText,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
              color: valueColor ?? (emphasize ? const Color(0xFF198754) : null),
            ),
          ),
        ],
      ),
    );
  }

  Widget _banner(String title) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      color: const Color(0xFF6B7280),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _hTable(List<String> headers, List<List<String>> rows) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        return SizedBox(
          width: width,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: const WidgetStatePropertyAll<Color>(
                AppTheme.brandPrimary,
              ),
              headingTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
              dataTextStyle: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              columns: <DataColumn>[
                for (final String header in headers)
                  DataColumn(label: Text(header)),
              ],
              rows: <DataRow>[
                for (final List<String> row in rows)
                  DataRow(
                    cells: <DataCell>[
                      for (final String cell in row)
                        DataCell(
                          SizedBox(
                            width: cell.length > 40 ? 220 : null,
                            child: Text(cell),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _inspectionPhotos({
    required String selfieLabel,
    required List<String> selfies,
    required List<String> siteImages,
  }) {
    return <Widget>[
      if (selfies.isEmpty)
        _storedLine(label: selfieLabel, path: '')
      else
        for (final String path in selfies)
          _storedLine(
            label: selfies.length == 1
                ? selfieLabel
                : '$selfieLabel: ${RfiStoredFile.fileName(path)}',
            path: path,
          ),
      if (siteImages.isNotEmpty) ...<Widget>[
        const Padding(
          padding: EdgeInsets.only(top: 4, bottom: 2),
          child: Text(
            'Site Images',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        for (final String path in siteImages)
          _storedLine(label: RfiStoredFile.fileName(path), path: path),
      ],
    ];
  }

  List<Widget> _supportDocs(
    BuildContext context,
    String title,
    List<RfiValidationAttachment> documents,
  ) {
    return <Widget>[
      const SizedBox(height: 12),
      Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      ),
      for (final RfiValidationAttachment document in documents) ...<Widget>[
        const SizedBox(height: 8),
        Text(
          'Description: ${rfiLogDialogText(document.description)}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        _supportLine(document.fileName),
      ],
    ];
  }

  Widget _supportLine(String path) {
    final String name = RfiStoredFile.fileName(path);
    if (path.trim().isEmpty) {
      return Text(
        rfiLogDialogText(''),
        style: const TextStyle(fontWeight: FontWeight.w700),
      );
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: () => _openSupport(path),
        child: Text(name.isEmpty ? path : name),
      ),
    );
  }

  Future<void> _openSupport(String path) async {
    final String fileName = path.trim();
    if (fileName.isEmpty) {
      await _fileUnavailable();
      return;
    }
    if (RfiStoredFile.isHttpUrl(fileName)) {
      await _openStored(fileName);
      return;
    }
    final String name = RfiStoredFile.fileName(fileName);
    try {
      final Uint8List bytes = await ref
          .read(rfiLogRemoteDataSourceProvider)
          .previewNamedFile(
            fileName: name.isEmpty ? fileName : name,
            dir: 'support',
          );
      if (!mounted) {
        return;
      }
      await _presentBytes(bytes, fileName: RfiStoredFile.fileName(fileName));
    } on Object {
      if (mounted) {
        await _fileUnavailable();
      }
    }
  }

  Widget _storedLine({required String label, required String path}) {
    if (path.trim().isEmpty) {
      return Text(label, style: const TextStyle(fontWeight: FontWeight.w700));
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(onPressed: () => _openStored(path), child: Text(label)),
    );
  }

  Widget _attachmentLine(RfiValidationAttachment attachment) {
    final String label = RfiStoredFile.fileName(attachment.fileName);
    if (attachment.fileName.trim().isEmpty) {
      return Text(
        rfiLogDialogText(''),
        style: const TextStyle(fontWeight: FontWeight.w700),
      );
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: () => _openAttachment(attachment),
        child: Text(label.isEmpty ? attachment.fileName : label),
      ),
    );
  }
}
