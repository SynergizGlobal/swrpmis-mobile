import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_log_report.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_report.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_log_links.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_stored_file.dart';

typedef RfiLogPdfSection = List<pw.Widget> Function(RfiLogPdfScope scope);

class RfiLogPdfFonts {
  const RfiLogPdfFonts({
    required this.regular,
    required this.bold,
    required this.unicode,
  });

  final pw.Font regular;
  final pw.Font bold;
  final bool unicode;

  factory RfiLogPdfFonts.helvetica() {
    return RfiLogPdfFonts(
      regular: pw.Font.helvetica(),
      bold: pw.Font.helveticaBold(),
      unicode: false,
    );
  }
}

class RfiLogPdfScope {
  const RfiLogPdfScope({
    required this.report,
    required this.fonts,
    required this.sanitize,
  });

  final RfiLogReport report;
  final RfiLogPdfFonts fonts;
  final bool sanitize;

  String text(String value) {
    final String shown = value.trim().isEmpty ? RfiLogLinks.pdfBlank : value;
    return sanitize ? _winAnsi(shown) : shown;
  }
}

class RfiLogPdf {
  const RfiLogPdf._();

  static const PdfColor _navy = PdfColor.fromInt(0xFF0B2F63);
  static const PdfColor _green = PdfColor.fromInt(0xFF198754);
  static const PdfColor _red = PdfColor.fromInt(0xFFDC2626);
  static const PdfColor _orange = PdfColor.fromInt(0xFFEA580C);

  static Future<Uint8List> build({
    required RfiLogReport report,
    required RfiLogPdfFonts fonts,
    Uint8List? logoBytes,
  }) async {
    final List<({RfiLogPdfFonts fonts, bool sanitize, Uint8List? logo})>
    attempts = <({RfiLogPdfFonts fonts, bool sanitize, Uint8List? logo})>[
      (fonts: fonts, sanitize: !fonts.unicode, logo: logoBytes),
      (fonts: fonts, sanitize: true, logo: null),
      (fonts: RfiLogPdfFonts.helvetica(), sanitize: true, logo: null),
    ];
    Object? lastError;
    for (final ({RfiLogPdfFonts fonts, bool sanitize, Uint8List? logo}) attempt
        in attempts) {
      try {
        final Uint8List bytes = await _save(
          report: report,
          fonts: attempt.fonts,
          logoBytes: attempt.logo,
          sanitize: attempt.sanitize,
        );
        if (bytes.length >= 4 &&
            bytes[0] == 0x25 &&
            bytes[1] == 0x50 &&
            bytes[2] == 0x44 &&
            bytes[3] == 0x46) {
          return bytes;
        }
      } on Object catch (error) {
        lastError = error;
      }
    }
    if (lastError != null) {
      throw lastError;
    }
    return Uint8List(0);
  }

  static Future<Uint8List> _save({
    required RfiLogReport report,
    required RfiLogPdfFonts fonts,
    required Uint8List? logoBytes,
    required bool sanitize,
  }) async {
    final RfiLogPdfScope scope = RfiLogPdfScope(
      report: report,
      fonts: fonts,
      sanitize: sanitize,
    );
    final pw.Document document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        maxPages: 40,
        margin: const pw.EdgeInsets.fromLTRB(28, 24, 28, 28),
        build: (pw.Context context) {
          return <pw.Widget>[
            ...header(scope, logoBytes),
            ...fieldGrid(scope),
            for (final RfiLogPdfSection section in sections())
              ...section(scope),
          ];
        },
      ),
    );
    return document.save();
  }

  static List<pw.Widget> header(RfiLogPdfScope scope, Uint8List? logoBytes) {
    pw.Widget mark = pw.SizedBox(width: 46, height: 46);
    if (logoBytes != null && RfiStoredFile.looksLikeImage(logoBytes)) {
      mark = pw.Image(
        pw.MemoryImage(logoBytes),
        width: 46,
        height: 46,
        fit: pw.BoxFit.contain,
      );
    }
    return <pw.Widget>[
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: <pw.Widget>[
          mark,
          pw.Expanded(
            child: pw.Text(
              scope.text(RfiLogLinks.clientName),
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(font: scope.fonts.bold, fontSize: 14),
            ),
          ),
          pw.SizedBox(width: 46),
        ],
      ),
      pw.SizedBox(height: 10),
      pw.Center(
        child: pw.Text(
          scope.text('REQUEST FOR INSPECTION (RFI) REPORT'),
          style: pw.TextStyle(font: scope.fonts.bold, fontSize: 12),
        ),
      ),
      pw.SizedBox(height: 6),
      pw.Divider(thickness: 1, color: PdfColors.black),
      pw.SizedBox(height: 8),
    ];
  }

  static List<pw.Widget> fieldGrid(RfiLogPdfScope scope) {
    final RfiLogReportDetails details = scope.report.details;
    final String authority = details.engineerAuthority.trim().isEmpty
        ? 'N/A'
        : details.engineerAuthority;
    final List<(String, String)> pairs = <(String, String)>[
      ('Authority Engineer:', authority),
      ('RFI ID:', rfiLogPdfText(details.rfiId)),
      ('RFI Raised Date:', rfiLogPdfText(details.dateOfCreation)),
      ('Project:', rfiLogPdfText(details.project)),
      ('Contract:', rfiLogPdfText(details.contract)),
      ('Contract ID:', rfiLogPdfText(details.contractId)),
      ('Structure Type:', rfiLogPdfText(details.structureType)),
      ('Structure:', rfiLogPdfText(details.structure)),
      ('Component:', rfiLogPdfText(details.component)),
      ('Element:', rfiLogPdfText(details.element)),
      ('Activity:', rfiLogPdfText(details.activity)),
      ('RFI Description:', rfiLogPdfText(details.rfiDescription)),
      if (details.workLocationDetailsLine.isNotEmpty)
        (
          'Structure Type/Structure/Component/Element/Chainage From/Chainage To/Layer/Rfi-Description:',
          rfiLogPdfText(details.workLocationDetailsLine),
        ),
      ('RFI Category:', rfiLogPdfText(details.rfiCategory)),
      ('Type of RFI:', rfiLogPdfText(details.typeOfRfi)),
      ('Enclosures:', rfiLogPdfText(details.enclosures)),
      (
        'Contractor:',
        rfiLogPdfText(
          details.contractor.trim().isEmpty
              ? RfiLogLinks.dialogMissing
              : details.contractor,
        ),
      ),
      (
        "Contractor's Representative:",
        rfiLogPdfText(details.contractorRepresentative),
      ),
      (
        'Client Representative:',
        rfiLogPdfText(
          details.clientRepresentative.trim().isEmpty
              ? RfiLogLinks.dialogMissing
              : details.clientRepresentative,
        ),
      ),
      (
        'Chainage:',
        rfiLogPdfText(
          details.chainageText.trim().isEmpty
              ? RfiLogLinks.dialogMissing
              : details.chainageText,
        ),
      ),
      if (details.chainageFrom.isNotEmpty)
        ('Chainage From:', rfiLogPdfText(details.chainageFrom)),
      if (details.chainageTo.isNotEmpty)
        ('Chainage To:', rfiLogPdfText(details.chainageTo)),
      if (details.layer.isNotEmpty) ('Layer:', rfiLogPdfText(details.layer)),
      for (final (String label, String value) in details.earthworkDetailPairs)
        ('$label:', rfiLogPdfText(value)),
      (
        'Proposed Inspection Date:',
        rfiLogPdfText(details.proposedDateOfInspection),
      ),
      ('Proposed Time:', rfiLogPdfText(details.proposedInspectionTime)),
      ('Contractor Inspected Date:', rfiLogPdfText(details.conInspDate)),
      ('Contractor Inspection Time:', rfiLogPdfText(details.conInspTime)),
      (
        'Client Inspection Date:',
        rfiLogPdfText(
          details.enggInspDate.trim().isEmpty
              ? RfiLogLinks.dialogMissing
              : details.enggInspDate,
        ),
      ),
      ('Description:', rfiLogPdfText(details.descriptionByContractor)),
      ('Contractor Location:', rfiLogPdfText(details.conLocation)),
      ('Client Location:', rfiLogPdfText(details.clientLocation)),
      ('Inspection Test Type:', rfiLogPdfText(details.typeOfTest)),
      ('Inspection Status:', rfiLogPdfText(details.testStatus)),
      ('DyHod:', rfiLogPdfText(details.dyHodUserName)),
      ('RFI Raised By:', rfiLogPdfText(details.rfiRaisedBy)),
      ('RFI Inspected By:', rfiLogPdfText(details.rfiInspectedBy)),
      ('RFI Verified By:', rfiLogPdfText(details.rfiVerifiedBy)),
    ];
    final String status = details.statusText.trim().isEmpty
        ? RfiLogLinks.pdfBlank
        : details.statusText;
    final String upperStatus = status.trim().toUpperCase();
    final PdfColor statusColor = status == RfiLogLinks.pdfBlank
        ? PdfColors.black
        : (upperStatus == 'REJECTED (ACTUALS CLEARED)' ||
              upperStatus == 'REJECTED' ||
              upperStatus == 'DELETED')
        ? _red
        : upperStatus == 'REOPENED'
        ? _orange
        : _green;
    return <pw.Widget>[
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Text(
                  scope.text('Client:'),
                  style: pw.TextStyle(font: scope.fonts.bold, fontSize: 9),
                ),
                pw.Text(
                  scope.text(RfiLogLinks.clientName),
                  style: pw.TextStyle(font: scope.fonts.bold, fontSize: 9),
                ),
              ],
            ),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: <pw.Widget>[
              pw.Text(
                scope.text('RFI Status:'),
                style: pw.TextStyle(font: scope.fonts.bold, fontSize: 9),
              ),
              pw.Text(
                scope.text(status),
                style: pw.TextStyle(
                  font: scope.fonts.bold,
                  fontSize: 9,
                  color: statusColor,
                ),
              ),
            ],
          ),
        ],
      ),
      pw.SizedBox(height: 8),
      pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.4),
        columnWidths: const <int, pw.TableColumnWidth>{
          0: pw.FlexColumnWidth(1.25),
          1: pw.FlexColumnWidth(1.75),
          2: pw.FlexColumnWidth(1.25),
          3: pw.FlexColumnWidth(1.75),
        },
        children: <pw.TableRow>[
          for (int index = 0; index < pairs.length; index += 2)
            pw.TableRow(
              children: <pw.Widget>[
                _label(scope, pairs[index].$1),
                _value(scope, pairs[index].$2),
                if (index + 1 < pairs.length) ...<pw.Widget>[
                  _label(scope, pairs[index + 1].$1),
                  _value(scope, pairs[index + 1].$2),
                ] else ...<pw.Widget>[_label(scope, ''), _value(scope, '')],
              ],
            ),
        ],
      ),
      pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.4),
        columnWidths: const <int, pw.TableColumnWidth>{
          0: pw.FlexColumnWidth(1.25),
          1: pw.FlexColumnWidth(4.75),
        },
        children: <pw.TableRow>[
          pw.TableRow(
            children: <pw.Widget>[
              _label(scope, 'Contractor Inspection Comment:'),
              _value(scope, rfiLogPdfText(details.conInspComment)),
            ],
          ),
          pw.TableRow(
            children: <pw.Widget>[
              _label(scope, 'Engineer Inspection Comment:'),
              _value(scope, rfiLogPdfText(details.enggInspComment)),
            ],
          ),
          if (details.clearActualsRejectedReason.isNotEmpty)
            pw.TableRow(
              children: <pw.Widget>[
                _label(scope, 'Reason for Clearing RFI from Activity:'),
                _value(
                  scope,
                  rfiLogPdfText(details.clearActualsRejectedReason),
                ),
              ],
            ),
          if (details.clearActualsRejectedUserName.isNotEmpty)
            pw.TableRow(
              children: <pw.Widget>[
                _label(scope, 'Cleared from Activity By:'),
                _value(
                  scope,
                  rfiLogPdfText(details.clearActualsRejectedUserName),
                ),
              ],
            ),
        ],
      ),
    ];
  }

  static List<RfiLogPdfSection> sections() {
    return <RfiLogPdfSection>[
      workSection,
      materialSection,
      measurementSection,
      checklistSection,
      validationSection,
      inspectionPhotoSection,
      enclosureSection,
      attachmentSection,
      testReportSection,
    ];
  }

  static List<pw.Widget> materialSection(RfiLogPdfScope scope) {
    if (scope.report.materialDetails.isEmpty) {
      return const <pw.Widget>[];
    }
    return <pw.Widget>[
      pw.SizedBox(height: 16),
      _title(scope, 'Material Details'),
      pw.SizedBox(height: 6),
      _dataTable(
        scope,
        const <String>['Material', 'Inspection Quantity'],
        <List<String>>[
          for (final RfiValidationMaterialDetail row
              in scope.report.materialDetails)
            <String>[
              rfiLogPdfText(row.material),
              rfiLogPdfText(row.inspectionQuantity),
            ],
        ],
      ),
    ];
  }

  static List<pw.Widget> workSection(RfiLogPdfScope scope) {
    if (scope.report.workDetails.isEmpty) {
      return const <pw.Widget>[];
    }
    return <pw.Widget>[
      pw.SizedBox(height: 16),
      _title(scope, 'Work Details'),
      pw.SizedBox(height: 6),
      _dataTable(
        scope,
        const <String>[
          'Activity Name',
          'Unit',
          'Scope',
          'Completed Till Date',
          'Inspection Quantity',
        ],
        <List<String>>[
          for (final RfiLogWorkDetail row in scope.report.workDetails)
            <String>[
              rfiLogPdfText(row.activityName),
              rfiLogPdfText(row.unit),
              rfiLogPdfText(row.scope),
              rfiLogPdfText(row.completedTillDate),
              rfiLogPdfText(row.inspectionQuantity),
            ],
        ],
      ),
    ];
  }

  static List<pw.Widget> measurementSection(RfiLogPdfScope scope) {
    if (scope.report.measurements.isEmpty) {
      return const <pw.Widget>[];
    }
    return <pw.Widget>[
      pw.SizedBox(height: 16),
      _title(scope, 'Measurement Details'),
      pw.SizedBox(height: 6),
      _dataTable(
        scope,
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
          for (final RfiLogMeasurement row in scope.report.measurements)
            <String>[
              rfiLogPdfText(row.component),
              rfiLogPdfText(row.element),
              rfiLogPdfText(row.activityName),
              rfiLogPdfText(row.description),
              rfiLogPdfText(row.measurementType),
              rfiLogPdfText(row.units),
              rfiLogPdfText(row.length),
              rfiLogPdfText(row.breadth),
              rfiLogPdfText(row.height),
              rfiLogPdfText(row.weight),
              rfiLogPdfText(row.count),
              rfiLogPdfText(row.totalQty),
            ],
        ],
        flex: const <int>[3, 3, 3, 3, 2, 2, 2, 2, 2, 2, 2, 2],
      ),
    ];
  }

  static List<pw.Widget> checklistSection(RfiLogPdfScope scope) {
    final RfiLogReportDetails details = scope.report.details;
    if (scope.report.checklistItems.isEmpty) {
      return <pw.Widget>[
        pw.SizedBox(height: 14),
        pw.Center(
          child: pw.Text(
            scope.text('No checklist items found.'),
            style: pw.TextStyle(font: scope.fonts.regular, fontSize: 9),
          ),
        ),
      ];
    }
    final List<pw.Widget> blocks = <pw.Widget>[];
    for (final RfiLogChecklistGroup group in scope.report.checklistGroups) {
      final String description = group.rfiDescription.isEmpty
          ? details.rfiDescription
          : group.rfiDescription;
      blocks
        ..add(pw.SizedBox(height: 14))
        ..add(
          _banner(
            scope,
            group.enclosureName.trim().isEmpty
                ? rfiLogPdfText(description)
                : group.enclosureName,
          ),
        )
        ..add(pw.SizedBox(height: 4))
        ..add(_remarkLine(scope, 'RFI Description:', description))
        ..add(
          group.gradeOfConcrete.trim().isEmpty
              ? pw.SizedBox()
              : _remarkLine(scope, 'Grade Of Concrete:', group.gradeOfConcrete),
        )
        ..add(pw.SizedBox(height: 4))
        ..add(
          _dataTable(
            scope,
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
                  rfiLogPdfText(group.items[index].checklistDescription),
                  rfiLogPdfText(group.items[index].conStatus),
                  rfiLogPdfText(group.items[index].aeStatus),
                  rfiLogPdfText(group.items[index].contractorRemark),
                  rfiLogPdfText(group.items[index].aeRemark),
                ],
            ],
            flex: const <int>[1, 4, 2, 2, 2, 2],
          ),
        );
    }
    return blocks;
  }

  static List<pw.Widget> validationSection(RfiLogPdfScope scope) {
    final RfiLogReportDetails details = scope.report.details;
    final List<RfiValidationHistoryRow> rows = scope.report.validationList;
    return <pw.Widget>[
      pw.SizedBox(height: 14),
      _banner(scope, 'RFI Validation Details'),
      pw.SizedBox(height: 6),
      if (rows.isEmpty)
        pw.Text(
          scope.text('No validation history found.'),
          style: pw.TextStyle(font: scope.fonts.regular, fontSize: 9),
        )
      else
        _dataTable(
          scope,
          rfiLogValidationHistoryHeaders,
          <List<String>>[
            for (int index = 0; index < rows.length; index++)
              rows[index].toTableCells(
                index,
                format: rfiLogPdfText,
                includeFileDescriptions: true,
              ),
          ],
          flex: const <int>[2, 3, 3, 3, 3, 3, 3, 5, 4, 5, 3],
          fontSize: 7,
        ),
      if (rows.isEmpty &&
          (details.validationStatus.isNotEmpty ||
              details.remarks.isNotEmpty ||
              details.validationComments.isNotEmpty)) ...<pw.Widget>[
        pw.SizedBox(height: 10),
        pw.Text(
          scope.text('Validation Status & Remarks:'),
          style: pw.TextStyle(font: scope.fonts.bold, fontSize: 10),
        ),
        pw.SizedBox(height: 4),
        _remarkLine(scope, 'Status:', details.validationStatus),
        _remarkLine(scope, 'Remarks:', details.remarks),
        _remarkLine(scope, 'Comment:', details.validationComments),
      ],
    ];
  }

  static List<pw.Widget> inspectionPhotoSection(RfiLogPdfScope scope) {
    final RfiLogReportDetails details = scope.report.details;
    return <pw.Widget>[
      pw.SizedBox(height: 14),
      _banner(scope, 'Contractor Inspection'),
      pw.SizedBox(height: 4),
      ..._photoLines(scope, 'Contractor Selfie', details.contractorSelfiePaths),
      ..._photoLines(scope, 'Site Images', details.imagesUploadedByContractor),
      pw.SizedBox(height: 10),
      _banner(scope, 'Client Inspection'),
      pw.SizedBox(height: 4),
      ..._photoLines(scope, 'Inspector Selfie', details.clientSelfiePaths),
      ..._photoLines(scope, 'Site Images', details.imagesUploadedByClient),
    ];
  }

  static List<pw.Widget> enclosureSection(RfiLogPdfScope scope) {
    final RfiLogReport report = scope.report;
    if (report.enclosures.isEmpty && report.enclosurePaths.isEmpty) {
      return <pw.Widget>[
        pw.SizedBox(height: 12),
        pw.Text(
          scope.text('No enclosures uploaded.'),
          style: pw.TextStyle(font: scope.fonts.regular, fontSize: 9),
        ),
      ];
    }
    return <pw.Widget>[
      pw.SizedBox(height: 12),
      _banner(scope, 'Enclosures Uploaded'),
      pw.SizedBox(height: 4),
      if (report.enclosures.isNotEmpty)
        _dataTable(
          scope,
          const <String>['RFI Description', 'Enclosure', 'File'],
          <List<String>>[
            for (final RfiValidationEnclosureFile enclosure
                in report.enclosures)
              <String>[
                rfiLogPdfText(enclosure.rfiDescription),
                rfiLogPdfText(enclosure.enclosureName),
                rfiLogPdfText(_fileLabel(enclosure.file)),
              ],
          ],
          flex: const <int>[3, 3, 4],
        )
      else
        for (final String path in report.enclosurePaths)
          _fileLine(scope, _fileLabel(path)),
    ];
  }

  static List<pw.Widget> attachmentSection(RfiLogPdfScope scope) {
    final RfiLogReport report = scope.report;
    final RfiLogReportDetails details = report.details;
    return <pw.Widget>[
      ..._describedFiles(
        scope,
        'Support Docs Uploaded By Contractor',
        details.conSupportFiles,
      ),
      ..._describedFiles(
        scope,
        'Support Docs Uploaded By Engineer',
        details.enggSupportFiles,
      ),
      ..._describedFiles(scope, 'Attached Documents', report.attachments),
    ];
  }

  static List<pw.Widget> testReportSection(RfiLogPdfScope scope) {
    final String path = scope.report.details.testSiteDocumentsContractor;
    return <pw.Widget>[
      pw.SizedBox(height: 12),
      _banner(scope, 'Test Report Uploaded By Contractor'),
      pw.SizedBox(height: 4),
      if (path.trim().isNotEmpty) _fileLine(scope, _fileLabel(path)),
    ];
  }

  static List<pw.Widget> _photoLines(
    RfiLogPdfScope scope,
    String label,
    List<String> paths,
  ) {
    if (paths.isEmpty) {
      if (label == 'Site Images') {
        return const <pw.Widget>[];
      }
      return <pw.Widget>[_fileLine(scope, label)];
    }
    return <pw.Widget>[
      pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 2),
        child: pw.Text(
          scope.text(
            '$label: ${paths.map(_fileLabel).where((String n) => n.isNotEmpty).join(', ')}',
          ),
          style: pw.TextStyle(font: scope.fonts.regular, fontSize: 9),
          lineSplitter: _breakLongWords,
        ),
      ),
    ];
  }

  static List<pw.Widget> _describedFiles(
    RfiLogPdfScope scope,
    String title,
    List<RfiValidationAttachment> files,
  ) {
    if (files.isEmpty) {
      return const <pw.Widget>[];
    }
    return <pw.Widget>[
      pw.SizedBox(height: 12),
      _banner(scope, title),
      pw.SizedBox(height: 4),
      _dataTable(
        scope,
        const <String>['File', 'Description'],
        <List<String>>[
          for (final RfiValidationAttachment file in files)
            <String>[
              rfiLogPdfText(_fileLabel(file.fileName)),
              'Description: ${rfiLogPdfText(file.description)}',
            ],
        ],
        flex: const <int>[3, 4],
      ),
    ];
  }

  static String _fileLabel(String path) {
    final String name = RfiStoredFile.fileName(path);
    return name.isEmpty ? path.trim() : name;
  }

  static pw.Widget _fileLine(RfiLogPdfScope scope, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Text(
        scope.text(value),
        style: pw.TextStyle(font: scope.fonts.regular, fontSize: 9),
        lineSplitter: _breakLongWords,
      ),
    );
  }

  static pw.Widget _banner(RfiLogPdfScope scope, String title) {
    return pw.Container(
      width: double.infinity,
      color: PdfColors.grey600,
      padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      alignment: pw.Alignment.center,
      child: pw.Text(
        scope.text(title),
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          font: scope.fonts.bold,
          fontSize: 10,
          color: PdfColors.white,
        ),
      ),
    );
  }

  static pw.Widget _title(RfiLogPdfScope scope, String title) {
    return _banner(scope, title);
  }

  static pw.Widget _remarkLine(
    RfiLogPdfScope scope,
    String label,
    String value,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: 12, bottom: 2),
      child: pw.RichText(
        text: pw.TextSpan(
          children: <pw.TextSpan>[
            pw.TextSpan(
              text: scope.text(label),
              style: pw.TextStyle(font: scope.fonts.bold, fontSize: 9),
            ),
            pw.TextSpan(
              text: scope.text(' ${rfiLogPdfText(value)}'),
              style: pw.TextStyle(font: scope.fonts.bold, fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _dataTable(
    RfiLogPdfScope scope,
    List<String> headers,
    List<List<String>> rows, {
    List<int>? flex,
    double fontSize = 8,
  }) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.4),
      columnWidths: <int, pw.TableColumnWidth>{
        for (int index = 0; index < headers.length; index++)
          index: pw.FlexColumnWidth(
            (flex == null ? 1 : flex[index]).toDouble(),
          ),
      },
      children: <pw.TableRow>[
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _navy),
          children: <pw.Widget>[
            for (final String header in headers) _headerCell(scope, header),
          ],
        ),
        for (final List<String> row in rows)
          pw.TableRow(
            children: <pw.Widget>[
              for (final String cell in row)
                _value(scope, cell, fontSize: fontSize),
            ],
          ),
      ],
    );
  }

  static pw.Widget _headerCell(RfiLogPdfScope scope, String label) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
      child: pw.Text(
        scope.text(label),
        style: pw.TextStyle(
          font: scope.fonts.bold,
          fontSize: 7,
          color: PdfColors.white,
        ),
        lineSplitter: _breakLongWords,
      ),
    );
  }

  static pw.Widget _label(RfiLogPdfScope scope, String label) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
      child: pw.Text(
        label.trim().isEmpty ? '' : scope.text(label),
        style: pw.TextStyle(font: scope.fonts.bold, fontSize: 8),
        lineSplitter: _breakLongWords,
      ),
    );
  }

  static pw.Widget _value(
    RfiLogPdfScope scope,
    String value, {
    double fontSize = 8,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
      child: pw.Text(
        value.trim().isEmpty ? '' : scope.text(value),
        style: pw.TextStyle(font: scope.fonts.regular, fontSize: fontSize),
        lineSplitter: _breakLongWords,
      ),
    );
  }
}

/// Lets long file names wrap inside narrow PDF cells.
List<String> _breakLongWords(String line) {
  final List<String> parts = <String>[];
  for (final String word in line.split(' ')) {
    if (parts.isNotEmpty) {
      parts.add('');
    }
    if (word.length <= 12) {
      parts.add(word);
      continue;
    }
    final StringBuffer chunk = StringBuffer();
    for (final int rune in word.runes) {
      chunk.writeCharCode(rune);
      final String ch = String.fromCharCode(rune);
      if (ch == '_' || ch == '-' || ch == '.' || ch == '/' || ch == '}') {
        parts.add(chunk.toString());
        chunk.clear();
      }
    }
    if (chunk.isNotEmpty) {
      parts.add(chunk.toString());
    }
  }
  return parts;
}

String _winAnsi(String value) {
  final StringBuffer buffer = StringBuffer();
  for (final int rune in value.runes) {
    if (rune == 0x00B3) {
      buffer.write('3');
    } else if (rune == 0x00B2) {
      buffer.write('2');
    } else if (rune == 0x2013 || rune == 0x2014) {
      buffer.write('-');
    } else if (rune <= 255) {
      buffer.writeCharCode(rune);
    } else {
      buffer.write('?');
    }
  }
  return buffer.toString();
}
