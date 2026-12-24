import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_user_role.dart';

class WorkRfiOption {
  const WorkRfiOption({required this.id, required this.label});

  final String id;
  final String label;
}

/// Element option tagged with its parent component for pairing.
class WorkRfiElementOption {
  const WorkRfiElementOption({
    required this.id,
    required this.label,
    required this.componentName,
    this.componentId = '',
  });

  final String id;
  final String label;
  final String componentName;
  final String componentId;

  WorkRfiOption toOption() => WorkRfiOption(id: id, label: label);
}

/// Activity row from `/getNewActivitiesUpdateActivitiesLists`.
class WorkRfiActivityOption {
  const WorkRfiActivityOption({
    required this.id,
    required this.label,
    this.component = '',
    this.element = '',
  });

  final String id;
  final String label;
  final String component;
  final String element;

  WorkRfiOption toOption() => WorkRfiOption(id: id, label: label);

  String get pairKey => '$id|$component|$element';
}

class WorkRfiComponentElementSelection {
  const WorkRfiComponentElementSelection({
    required this.componentName,
    this.elementName,
  });

  final String componentName;
  final String? elementName;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'componentName': componentName,
    'elementName': elementName,
  };
}

class WorkRfiContractOption {
  const WorkRfiContractOption({
    required this.id,
    required this.label,
    required this.projectId,
  });

  final String id;
  final String label;
  final String projectId;

  WorkRfiOption toOption() {
    return WorkRfiOption(id: id, label: label);
  }
}

class WorkRfiProjectCatalog {
  const WorkRfiProjectCatalog({
    required this.projects,
    required this.contracts,
  });

  final List<WorkRfiOption> projects;
  final List<WorkRfiContractOption> contracts;

  static const WorkRfiProjectCatalog empty = WorkRfiProjectCatalog(
    projects: <WorkRfiOption>[],
    contracts: <WorkRfiContractOption>[],
  );
}

class WorkRfiMeasureFields {
  const WorkRfiMeasureFields({
    this.length = false,
    this.breadth = false,
    this.height = false,
    this.weight = false,
    this.no = false,
    this.totalQty = false,
  });

  final bool length;
  final bool breadth;
  final bool height;
  final bool weight;
  final bool no;

  /// True when Total Qty is typed instead of computed (Percent).
  final bool totalQty;
}

class WorkRfiMeasurementDraft {
  const WorkRfiMeasurementDraft({
    required this.activityId,
    required this.activityName,
    this.key = '',
    this.component = '',
    this.element = '',
    this.description = '',
    this.measurementType = '',
    this.units = '',
    this.length = '',
    this.breadth = '',
    this.height = '',
    this.weight = '',
    this.no = '',
    this.totalQty = '',
  });

  final String activityId;
  final String activityName;

  /// Wire key: activityId, or `activityId__n1` for extra rows from "+".
  final String key;
  final String component;
  final String element;

  /// Per-row measurement description (optional on create/edit).
  final String description;
  final String measurementType;
  final String units;
  final String length;
  final String breadth;
  final String height;
  final String weight;
  final String no;

  /// Typed Total Qty; only used when the type has `totalQty` (Percent).
  final String totalQty;

  String get rowKey => key.trim().isEmpty ? activityId : key.trim();

  String get groupKey => '$activityId|$component|$element';
}

class WorkRfiSubmitDraft {
  const WorkRfiSubmitDraft({
    required this.project,
    required this.contract,
    required this.structureType,
    required this.structure,
    required this.component,
    required this.element,
    required this.activities,
    required this.descriptionIds,
    required this.rfiRequired,
    required this.typeOfRfi,
    required this.contractorRepresentative,
    required this.progressDate,
    required this.dateOfSubmission,
    required this.timeOfInspection,
    required this.dateOfInspection,
    required this.enclosureIds,
    required this.description,
    this.structureName = '',
    this.componentIds = const <String>[],
    this.elementIds = const <String>[],
    this.chainageFrom = '',
    this.chainageTo = '',
    this.layer = '',
    this.today,
    this.originalTypeOfRfi = '',
    this.originalDateOfInspection = '',
    this.editing = false,
    this.action = workRfiFixedAction,
  });

  final String project;
  final String contract;
  final String structureType;
  final String structure;
  final String structureName;

  /// Comma-joined component ids (create posts this as `component`).
  final String component;

  /// Comma-joined element ids (create posts this as `element`).
  final String element;
  final List<String> componentIds;
  final List<String> elementIds;
  final List<WorkRfiMeasurementDraft> activities;
  final List<String> descriptionIds;
  final String rfiRequired;
  final String typeOfRfi;
  final String contractorRepresentative;
  final String progressDate;
  final String dateOfSubmission;
  final String timeOfInspection;
  final String dateOfInspection;
  final List<String> enclosureIds;
  final String description;
  final String chainageFrom;
  final String chainageTo;
  final String layer;

  /// Local calendar date used for the Date of Inspection rule. Defaults to the
  /// device's current local date; tests inject a fixed value.
  final DateTime? today;

  /// Saved Type of RFI / Date of Inspection of the RFI being edited (empty on
  /// create). An unchanged saved pair is exempt from the Date of Inspection
  /// rule so an existing RFI with a past inspection date can still be edited.
  final String originalTypeOfRfi;
  final String originalDateOfInspection;

  /// True when the draft updates an existing RFI. Edit keeps posting measurement
  /// factors as JSON numbers; create posts them as strings like the web form.
  final bool editing;

  /// Posted as `action`: Create on create; Update, Reassign or Rescheduled on
  /// edit.
  final String action;
}

class WorkRfiDetail {
  const WorkRfiDetail({
    required this.id,
    required this.project,
    required this.contract,
    required this.structureType,
    required this.structure,
    required this.component,
    required this.element,
    required this.activity,
    required this.activityList,
    required this.rfiDescriptionList,
    required this.enclosuresList,
    required this.rfiRequired,
    required this.action,
    required this.typeOfRfi,
    required this.userIdOfRepresentative,
    required this.nameOfRepresentative,
    required this.timeOfInspection,
    required this.dateOfSubmission,
    required this.dateOfInspection,
    required this.progressDate,
    required this.description,
    required this.measurements,
    this.chainageFrom = '',
    this.chainageTo = '',
    this.layer = '',
  });

  final int? id;
  final String project;
  final String contract;
  final String structureType;
  final String structure;
  final String component;
  final String element;
  final String activity;
  final List<String> activityList;
  final List<String> rfiDescriptionList;
  final List<String> enclosuresList;
  final String rfiRequired;
  final String action;
  final String typeOfRfi;
  final String userIdOfRepresentative;
  final String nameOfRepresentative;
  final String timeOfInspection;
  final String dateOfSubmission;
  final String dateOfInspection;
  final String progressDate;
  final String description;
  final List<WorkRfiMeasurementDraft> measurements;
  final String chainageFrom;
  final String chainageTo;
  final String layer;
}

class WorkRfiEditActivities {
  const WorkRfiEditActivities({required this.selected, required this.rows});

  final List<WorkRfiOption> selected;
  final List<WorkRfiMeasurementDraft> rows;
}

const List<String> workRfiMeasurementTypes = <String>[
  'Area',
  'Length',
  'Volume',
  'Number',
  'Weight',
  'Percent',
];

const List<WorkRfiOption> workRfiTypeOptions = <WorkRfiOption>[
  WorkRfiOption(id: 'Regular RFI', label: 'Regular RFI'),
  WorkRfiOption(id: 'Spot RFI', label: 'Spot RFI'),
];

const String workRfiFixedAction = 'Create';

/// Action choices the web offers when editing a Work RFI. The label is also
/// the value posted as `action`.
const String workRfiActionUpdate = 'Update';
const String workRfiActionReassign = 'Reassign';

/// Value the web posts for the "Rescheduled" choice; the server sets status
/// RESCHEDULED only for this exact value.
const String workRfiActionRescheduled = 'Reschedule';

const List<WorkRfiOption> workRfiEditActions = <WorkRfiOption>[
  WorkRfiOption(id: workRfiActionUpdate, label: workRfiActionUpdate),
  WorkRfiOption(id: workRfiActionReassign, label: workRfiActionReassign),
  WorkRfiOption(id: workRfiActionRescheduled, label: 'Rescheduled'),
];

/// Edit always opens on Update, as the web does, whatever was saved before.
const String workRfiDefaultEditAction = workRfiActionUpdate;

/// Reassign hands the RFI to another contractor's representative.
bool workRfiActionUnlocksRepresentative(String action) =>
    action == workRfiActionReassign;

/// Rescheduled moves the inspection to a new date and time.
bool workRfiActionUnlocksSchedule(String action) =>
    action == workRfiActionRescheduled;

const String workRfiRegularRfi = 'Regular RFI';
const String workRfiSpotRfi = 'Spot RFI';

/// Days after today that a Regular RFI inspection must be at the earliest.
const int workRfiRegularLeadDays = 2;

const String workRfiChooseTypeFirstMessage =
    'Please choose Type of RFI before selecting Date of Inspection.';
const String workRfiRegularDateRule =
    'Date of Inspection for a Regular RFI must be at least 2 days from today.';
const String workRfiSpotDateRule =
    'Date of Inspection for a Spot RFI cannot be in the past.';

/// Strips the time of day, keeping the local calendar date.
DateTime workRfiDateOnly(DateTime value) {
  return DateTime(value.year, value.month, value.day);
}

/// Earliest allowed Date of Inspection for [typeOfRfi] given [today]
/// (date only). Returns null when the type is not a known type.
DateTime? workRfiEarliestInspectionDate({
  required String typeOfRfi,
  required DateTime today,
}) {
  final DateTime base = workRfiDateOnly(today);
  return switch (typeOfRfi.trim()) {
    workRfiRegularRfi => DateTime(
      base.year,
      base.month,
      base.day + workRfiRegularLeadDays,
    ),
    workRfiSpotRfi => base,
    _ => null,
  };
}

/// Rule message for [typeOfRfi] when [date] breaks it, otherwise null.
/// A null date or an unknown type is not judged here.
String? workRfiInspectionDateRuleError({
  required String typeOfRfi,
  required DateTime? date,
  required DateTime today,
}) {
  if (date == null) {
    return null;
  }
  final DateTime? earliest = workRfiEarliestInspectionDate(
    typeOfRfi: typeOfRfi,
    today: today,
  );
  if (earliest == null || !workRfiDateOnly(date).isBefore(earliest)) {
    return null;
  }
  return typeOfRfi.trim() == workRfiRegularRfi
      ? workRfiRegularDateRule
      : workRfiSpotDateRule;
}

bool workRfiInspectionDateAllowed({
  required String typeOfRfi,
  required DateTime date,
  required DateTime today,
}) {
  return workRfiEarliestInspectionDate(typeOfRfi: typeOfRfi, today: today) !=
          null &&
      workRfiInspectionDateRuleError(
            typeOfRfi: typeOfRfi,
            date: date,
            today: today,
          ) ==
          null;
}

/// The Date of Inspection to keep after Type of RFI changes to [newType]:
/// the current date if it still satisfies the new rule, otherwise null.
DateTime? workRfiInspectionDateAfterTypeChange({
  required String newType,
  required DateTime? current,
  required DateTime today,
}) {
  if (current == null) {
    return null;
  }
  return workRfiInspectionDateAllowed(
        typeOfRfi: newType,
        date: current,
        today: today,
      )
      ? current
      : null;
}

const String workRfiChainageRule =
    'Chainages From & To shall be multiples of 10 (must be divisible by 10, no decimals).';

/// Web Layer dropdown ends with this fixed option after Layer 1…N.
const String workRfiSubgradeTopLayer = 'Subgrade Top Layer';

/// Fallback Layer 1…N when the layer-range API is unavailable.
const int workRfiDefaultMinLayer = 1;
const int workRfiDefaultMaxLayer = 3;

class WorkRfiLayerRange {
  const WorkRfiLayerRange({required this.minLayer, required this.maxLayer});

  final int minLayer;
  final int maxLayer;
}

String _workRfiStructureTypeKey(String structureType) =>
    structureType.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Earthwork/Blanketing additional inspection fields (FDD, compaction, …)
/// when RFI Required is Yes — gated for both structure types so Blanketing
/// works once data exists.
bool rfiShowsEarthworkInspectionFields({
  required String structureType,
  required String isRfiRequired,
}) {
  if (!workRfiIsEarthworkOrBlanketing(structureType)) {
    return false;
  }
  return isRfiRequiredYes(isRfiRequired);
}

/// Step-1 section title matching the web Blanketing/Earthwork inspection form.
String rfiEarthworkInspectionSectionTitle(String structureType) {
  final String key = _workRfiStructureTypeKey(structureType);
  if (key == 'blanketing') {
    return 'Blanketing Inspection Details';
  }
  if (key == 'earthwork') {
    return 'Earthwork Inspection Details';
  }
  return 'Additional Inspection Details';
}

bool workRfiIsEarthworkOrBlanketing(String structureType) {
  final String key = _workRfiStructureTypeKey(structureType);
  return key == 'earthwork' || key == 'blanketing';
}

bool workRfiIsTrackWork(String structureType) =>
    _workRfiStructureTypeKey(structureType) == 'track work';

/// Blanketing, Earthwork, and Track Work show Chainage From / To (web create).
bool workRfiShowsChainage(String structureType) =>
    workRfiIsEarthworkOrBlanketing(structureType) ||
    workRfiIsTrackWork(structureType);

/// Layer is required only for Blanketing and Earthwork — not Track Work.
bool workRfiShowsLayer(String structureType) =>
    workRfiIsEarthworkOrBlanketing(structureType);

/// Activity id the server expects for Earthwork and Blanketing. Those types
/// have no strip-chart activity; the web form posts the string "0".
const String workRfiLocalActivityWireId = '0';

/// The activity id that goes on the wire for [row]. Earthwork and Blanketing
/// use a local option id (the structure-type name) that the server cannot
/// parse as an Integer, so it is replaced by [workRfiLocalActivityWireId].
/// Every other type keeps the strip-chart activity id.
String workRfiPostedActivityId({
  required String structureType,
  required String activityId,
}) {
  if (workRfiIsEarthworkOrBlanketing(structureType)) {
    return workRfiLocalActivityWireId;
  }
  return activityId.trim();
}

bool _isNumericId(String value) => RegExp(r'^\d+$').hasMatch(value);

List<WorkRfiOption> workRfiLayerOptions({
  required int minLayer,
  required int maxLayer,
}) {
  if (minLayer > maxLayer) {
    return const <WorkRfiOption>[
      WorkRfiOption(
        id: workRfiSubgradeTopLayer,
        label: workRfiSubgradeTopLayer,
      ),
    ];
  }
  return <WorkRfiOption>[
    for (var layer = minLayer; layer <= maxLayer; layer++)
      WorkRfiOption(id: 'Layer $layer', label: 'Layer $layer'),
    const WorkRfiOption(
      id: workRfiSubgradeTopLayer,
      label: workRfiSubgradeTopLayer,
    ),
  ];
}

String workRfiChainageAlert(String fieldLabel) {
  return '$fieldLabel must be a whole number divisible by 10. Please re-enter.';
}

/// Metres for a chainage typed as plain metres (`12500`) or web `km+mmm`
/// (`12+500` → 12500). Returns null when the text is empty or not parseable.
int? workRfiParseChainageMeters(String raw) {
  final String text = raw.trim();
  if (text.isEmpty) {
    return null;
  }
  if (RegExp(r'^\d+$').hasMatch(text)) {
    return int.tryParse(text);
  }
  final RegExpMatch? plus = RegExp(r'^(\d+)\+(\d{1,3})$').firstMatch(text);
  if (plus == null) {
    return null;
  }
  final int? km = int.tryParse(plus.group(1)!);
  final int? metres = int.tryParse(plus.group(2)!);
  if (km == null || metres == null || metres >= 1000) {
    return null;
  }
  return km * 1000 + metres;
}

bool workRfiChainageAccepted(String raw) {
  final int? meters = workRfiParseChainageMeters(raw);
  if (meters == null) {
    return false;
  }
  return meters % 10 == 0;
}

String? workRfiChainageError(String raw, {required String fieldLabel}) {
  final String text = raw.trim();
  if (text.isEmpty || workRfiChainageAccepted(text)) {
    return null;
  }
  return workRfiChainageAlert(fieldLabel);
}

String workRfiPostedChainage(String raw) {
  final int? meters = workRfiParseChainageMeters(raw);
  if (meters == null || meters % 10 != 0) {
    return '';
  }
  return meters.toString();
}

String workRfiPostedLayer(String raw) {
  final String text = raw.trim();
  if (text.isEmpty) {
    return '';
  }
  if (text.toLowerCase() == workRfiSubgradeTopLayer.toLowerCase()) {
    return workRfiSubgradeTopLayer;
  }
  final RegExpMatch? labeled = RegExp(
    r'^Layer\s+(\d+)$',
    caseSensitive: false,
  ).firstMatch(text);
  if (labeled != null) {
    return 'Layer ${int.parse(labeled.group(1)!)}';
  }
  final RegExpMatch? bare = RegExp(r'^(\d+)$').firstMatch(text);
  if (bare != null) {
    return 'Layer ${int.parse(bare.group(1)!)}';
  }
  return '';
}

WorkRfiMeasureFields workRfiFieldsFor(String type) {
  return switch (type) {
    'Area' => const WorkRfiMeasureFields(length: true, breadth: true, no: true),
    'Length' => const WorkRfiMeasureFields(length: true, no: true),
    'Volume' => const WorkRfiMeasureFields(
      length: true,
      breadth: true,
      height: true,
      no: true,
    ),
    'Number' => const WorkRfiMeasureFields(no: true),
    // Weight + No. stay editable; Total Qty uses Weight only (web create).
    'Weight' => const WorkRfiMeasureFields(weight: true, no: true),
    // Like the web: L/B/H/Weight/No. stay disabled and Total Qty is typed.
    'Percent' => const WorkRfiMeasureFields(totalQty: true),
    _ => const WorkRfiMeasureFields(),
  };
}

List<String> workRfiUnitsFor(String type) {
  return switch (type) {
    'Area' => const <String>['cm²', 'm²', 'km²', 'ft²'],
    'Length' => const <String>['mm', 'cm', 'm', 'km', 'in', 'ft'],
    'Volume' => const <String>['cm³', 'm³', 'km³', 'ft³'],
    'Number' => const <String>['Nos'],
    'Weight' => const <String>['kg', 'g', 'ton'],
    'Percent' => const <String>['%'],
    _ => const <String>[],
  };
}

num? workRfiTotalQty({
  required String measurementType,
  required String length,
  required String breadth,
  required String height,
  required String weight,
  required String no,
  String totalQty = '',
}) {
  final String type = measurementType.trim();
  if (type == 'Percent') {
    final num? typed = num.tryParse(totalQty.trim());
    return typed == null ? null : _whole(typed);
  }
  if (type == 'Weight') {
    final num? parsed = num.tryParse(weight.trim());
    return parsed == null ? null : _whole(parsed);
  }
  final WorkRfiMeasureFields fields = workRfiFieldsFor(type);
  final List<(bool, String)> factors = <(bool, String)>[
    (fields.length, length),
    (fields.breadth, breadth),
    (fields.height, height),
    (fields.weight, weight),
    (fields.no, no),
  ];
  num product = 1;
  var included = 0;
  for (final (bool enabled, String raw) in factors) {
    if (!enabled) {
      continue;
    }
    final String text = raw.trim();
    if (text.isEmpty) {
      return null;
    }
    final num? parsed = num.tryParse(text);
    if (parsed == null) {
      return null;
    }
    product *= parsed;
    included++;
  }
  if (included == 0) {
    return null;
  }
  return _whole(product);
}

/// Builds component/element pairs for the activities Lists API.
List<WorkRfiComponentElementSelection> workRfiComponentElementSelections({
  required List<WorkRfiOption> components,
  required List<WorkRfiElementOption> selectedElements,
}) {
  final List<WorkRfiComponentElementSelection> rows =
      <WorkRfiComponentElementSelection>[];
  for (final WorkRfiOption component in components) {
    final String name = component.label.trim().isEmpty
        ? component.id.trim()
        : component.label.trim();
    if (name.isEmpty) {
      continue;
    }
    final List<WorkRfiElementOption> matched = <WorkRfiElementOption>[
      for (final WorkRfiElementOption element in selectedElements)
        if (element.componentName.trim() == name ||
            (element.componentId.isNotEmpty &&
                element.componentId == component.id))
          element,
    ];
    if (matched.isEmpty) {
      rows.add(WorkRfiComponentElementSelection(componentName: name));
      continue;
    }
    for (final WorkRfiElementOption element in matched) {
      final String elementName = element.label.trim().isEmpty
          ? element.id.trim()
          : element.label.trim();
      rows.add(
        WorkRfiComponentElementSelection(
          componentName: name,
          elementName: elementName.isEmpty ? null : elementName,
        ),
      );
    }
  }
  return rows;
}

/// Unique activity names for the Activity multi-select.
List<WorkRfiOption> workRfiUniqueActivityNames(
  List<WorkRfiActivityOption> activities,
) {
  final Set<String> seen = <String>{};
  return <WorkRfiOption>[
    for (final WorkRfiActivityOption option in activities)
      if (option.label.trim().isNotEmpty && seen.add(option.label.trim()))
        WorkRfiOption(id: option.label.trim(), label: option.label.trim()),
  ];
}

/// Measurement rows for the selected activity names.
List<WorkRfiMeasurementDraft> workRfiRowsForSelectedActivityNames({
  required List<WorkRfiActivityOption> catalog,
  required List<String> selectedNames,
  required List<WorkRfiMeasurementDraft> existing,
}) {
  final Set<String> names = <String>{
    for (final String name in selectedNames)
      if (name.trim().isNotEmpty) name.trim(),
  };
  final Map<String, List<WorkRfiMeasurementDraft>> byGroup =
      <String, List<WorkRfiMeasurementDraft>>{};
  for (final WorkRfiMeasurementDraft row in existing) {
    byGroup
        .putIfAbsent(row.groupKey, () => <WorkRfiMeasurementDraft>[])
        .add(row);
  }
  final List<WorkRfiMeasurementDraft> next = <WorkRfiMeasurementDraft>[];
  for (final WorkRfiActivityOption option in catalog) {
    if (!names.contains(option.label.trim())) {
      continue;
    }
    final String group = option.pairKey;
    final List<WorkRfiMeasurementDraft>? kept = byGroup.remove(group);
    if (kept != null && kept.isNotEmpty) {
      next.addAll(kept);
      continue;
    }
    next.add(
      WorkRfiMeasurementDraft(
        activityId: option.id,
        activityName: option.label,
        key: option.id,
        component: option.component,
        element: option.element,
      ),
    );
  }
  return next;
}

String workRfiNextMeasurementKey({
  required String activityId,
  required List<WorkRfiMeasurementDraft> siblings,
}) {
  final String base = activityId.trim();
  if (base.isEmpty) {
    return 'row_${siblings.length + 1}';
  }
  if (!siblings.any((WorkRfiMeasurementDraft row) => row.rowKey == base)) {
    return base;
  }
  var index = 1;
  while (siblings.any(
    (WorkRfiMeasurementDraft row) => row.rowKey == '${base}__n$index',
  )) {
    index++;
  }
  return '${base}__n$index';
}

String? workRfiValidationMessage(WorkRfiSubmitDraft draft) {
  final List<String> missing = <String>[];
  final List<String> invalidActivities = <String>[];
  void requireText(String value, String label) {
    if (value.trim().isEmpty) {
      missing.add(label);
    }
  }

  requireText(draft.project, 'Project');
  requireText(draft.contract, 'Contract');
  requireText(draft.structureType, 'Structure Type');
  requireText(draft.structure, 'Structure');
  if (draft.componentIds.where((String id) => id.trim().isNotEmpty).isEmpty &&
      draft.component.trim().isEmpty) {
    missing.add('Component');
  }
  if (draft.elementIds.where((String id) => id.trim().isNotEmpty).isEmpty &&
      draft.element.trim().isEmpty) {
    missing.add('Element');
  }
  if (workRfiShowsChainage(draft.structureType)) {
    requireText(draft.chainageFrom, 'Chainage From');
    requireText(draft.chainageTo, 'Chainage To');
  }
  if (workRfiShowsLayer(draft.structureType)) {
    requireText(draft.layer, 'Layer');
  }
  if (draft.activities.isEmpty) {
    missing.add('Activity');
  }
  if (draft.descriptionIds.where((String id) => id.trim().isNotEmpty).isEmpty) {
    missing.add('RFI Description');
  }
  if (draft.rfiRequired != 'Yes' && draft.rfiRequired != 'No') {
    missing.add('RFI Required');
  }
  for (final WorkRfiMeasurementDraft row in draft.activities) {
    final String name = row.activityName.trim().isEmpty
        ? 'activity'
        : row.activityName.trim();
    final String wireId = workRfiPostedActivityId(
      structureType: draft.structureType,
      activityId: row.activityId,
    );
    if (!_isNumericId(wireId)) {
      invalidActivities.add(name);
    }
    if (!workRfiMeasurementTypes.contains(row.measurementType)) {
      missing.add('Type of Measurement for $name');
      continue;
    }
    final List<String> units = workRfiUnitsFor(row.measurementType);
    if (!units.contains(row.units)) {
      missing.add('Units for $name');
    }
    final WorkRfiMeasureFields fields = workRfiFieldsFor(row.measurementType);
    void requireNumber(bool enabled, String raw, String label) {
      if (!enabled) {
        return;
      }
      final String text = raw.trim();
      if (text.isEmpty || num.tryParse(text) == null) {
        missing.add('$label for $name');
      }
    }

    requireNumber(fields.length, row.length, 'Length');
    requireNumber(fields.breadth, row.breadth, 'Breadth');
    requireNumber(fields.height, row.height, 'Height');
    requireNumber(fields.weight, row.weight, 'Weight');
    // Weight Total Qty uses Weight only; No. is optional on the wire.
    if (row.measurementType != 'Weight') {
      requireNumber(fields.no, row.no, 'No.');
    }
    requireNumber(fields.totalQty, row.totalQty, 'Total Qty');
  }
  if (draft.rfiRequired == 'Yes') {
    requireText(draft.typeOfRfi, 'Type of RFI');
    requireText(
      draft.contractorRepresentative,
      "Name of Contractor's Representative",
    );
    if (workRfiApiTime(draft.timeOfInspection).isEmpty) {
      missing.add('Time of Inspection');
    }
    if (workRfiApiDate(draft.dateOfInspection).isEmpty) {
      missing.add('Date of Inspection');
    }
    if (workRfiApiDate(draft.dateOfSubmission).isEmpty) {
      missing.add('Date of Submission of RFI');
    }
    if (draft.enclosureIds.where((String id) => id.trim().isNotEmpty).isEmpty) {
      missing.add('Enclosures');
    }
  } else if (draft.rfiRequired == 'No') {
    if (workRfiApiDate(draft.progressDate).isEmpty) {
      missing.add('Progress Date');
    }
  }
  if (missing.isNotEmpty) {
    return 'Missing ${missing.join(', ')}.';
  }
  if (workRfiShowsChainage(draft.structureType)) {
    if (!workRfiChainageAccepted(draft.chainageFrom)) {
      return workRfiChainageAlert('Chainage From');
    }
    if (!workRfiChainageAccepted(draft.chainageTo)) {
      return workRfiChainageAlert('Chainage To');
    }
  }
  if (invalidActivities.isNotEmpty) {
    return 'Missing a valid activity for ${invalidActivities.join(', ')}. '
        'Please reselect the activity.';
  }
  return _inspectionDateRuleMessage(draft);
}

String? _inspectionDateRuleMessage(WorkRfiSubmitDraft draft) {
  if (draft.rfiRequired != 'Yes') {
    return null;
  }
  final DateTime? date = parseWorkRfiDate(draft.dateOfInspection);
  if (date == null) {
    return null;
  }
  final DateTime? original = parseWorkRfiDate(draft.originalDateOfInspection);
  final bool unchangedSavedDate =
      original != null &&
      workRfiDateOnly(original) == workRfiDateOnly(date) &&
      draft.originalTypeOfRfi.trim() == draft.typeOfRfi.trim();
  if (unchangedSavedDate) {
    return null;
  }
  return workRfiInspectionDateRuleError(
    typeOfRfi: draft.typeOfRfi,
    date: date,
    today: draft.today ?? DateTime.now(),
  );
}

Map<String, dynamic> buildWorkRfiPayload(WorkRfiSubmitDraft draft) {
  final bool yes = draft.rfiRequired == 'Yes';
  final bool no = draft.rfiRequired == 'No';
  final List<String> activityIds = <String>[];
  final Set<String> seenActivity = <String>{};
  for (final WorkRfiMeasurementDraft row in draft.activities) {
    if (row.activityId.trim().isEmpty) {
      continue;
    }
    final String wireId = workRfiPostedActivityId(
      structureType: draft.structureType,
      activityId: row.activityId,
    );
    if (seenActivity.add(wireId)) {
      activityIds.add(wireId);
    }
  }
  final List<String> descriptionIds = <String>[
    for (final String id in draft.descriptionIds)
      if (id.trim().isNotEmpty) id.trim(),
  ];
  final List<String> enclosureIds = yes
      ? <String>[
          for (final String id in draft.enclosureIds)
            if (id.trim().isNotEmpty) id.trim(),
        ]
      : <String>[];
  final List<String> componentIds = <String>[
    for (final String id in draft.componentIds)
      if (id.trim().isNotEmpty) id.trim(),
  ];
  if (componentIds.isEmpty) {
    for (final String part in draft.component.split(',')) {
      final String id = part.trim();
      if (id.isNotEmpty) {
        componentIds.add(id);
      }
    }
  }
  final List<String> elementIds = <String>[
    for (final String id in draft.elementIds)
      if (id.trim().isNotEmpty) id.trim(),
  ];
  if (elementIds.isEmpty) {
    for (final String part in draft.element.split(',')) {
      final String id = part.trim();
      if (id.isNotEmpty) {
        elementIds.add(id);
      }
    }
  }
  final String componentJoined = componentIds.join(',');
  final String elementJoined = elementIds.join(',');
  final bool postsChainage = workRfiShowsChainage(draft.structureType);
  final bool postsLayer = workRfiShowsLayer(draft.structureType);
  return <String, dynamic>{
    'project': draft.project,
    'contract': draft.contract,
    'structureType': draft.structureType,
    'structure': draft.structure,
    'component': componentJoined,
    'element': elementJoined,
    'chainageFrom': postsChainage
        ? workRfiPostedChainage(draft.chainageFrom)
        : '',
    'chainageTo': postsChainage ? workRfiPostedChainage(draft.chainageTo) : '',
    'layer': postsLayer ? workRfiPostedLayer(draft.layer) : '',
    'activity': activityIds.isEmpty ? '' : activityIds.first,
    'selectedActivities': activityIds,
    'rfiDescription': '',
    'selectedRfiDescriptions': descriptionIds,
    'rfiRequired': draft.rfiRequired,
    'action': draft.action.trim().isEmpty ? workRfiFixedAction : draft.action,
    'typeOfRfi': yes ? draft.typeOfRfi : '',
    'contractorRepresentative': yes ? draft.contractorRepresentative : '',
    'progressDate': no ? workRfiApiDate(draft.progressDate) : '',
    'dateOfSubmission': yes ? workRfiApiDate(draft.dateOfSubmission) : '',
    'timeOfInspection': yes ? workRfiApiTime(draft.timeOfInspection) : '',
    'dateOfInspection': yes ? workRfiApiDate(draft.dateOfInspection) : '',
    'boqItemRequired': '',
    'boqItem': '',
    'selectedEnclosures': enclosureIds,
    'description': draft.description,
    'componentIds': componentIds,
    'elementIds': elementIds,
    'activities': <Map<String, dynamic>>[
      for (final WorkRfiMeasurementDraft row in draft.activities)
        _activityPayload(
          row,
          structureType: draft.structureType,
          editing: draft.editing,
        ),
    ],
    'rfiDescriptions': descriptionIds,
    'enclosures': enclosureIds,
    'projectId': draft.project,
    'structureId': draft.structure,
    'structureName': draft.structureName,
  };
}

WorkRfiProjectCatalog parseWorkRfiProjectCatalog(dynamic data) {
  if (data is! Map) {
    return WorkRfiProjectCatalog.empty;
  }
  final Map<String, dynamic> map = Map<String, dynamic>.from(data);
  final List<WorkRfiOption> projects = _dedupeOptions(<WorkRfiOption>[
    for (final Map<String, dynamic> row in _rows(
      map['projectsList'] ?? map['projects'],
      isRecord: (Map<String, dynamic> row) =>
          row.containsKey('project_id_fk') ||
          row.containsKey('project_name') ||
          row.containsKey('projectId'),
    ))
      if (_projectOption(row) case final WorkRfiOption option) option,
  ]);
  return WorkRfiProjectCatalog(
    projects: projects,
    contracts: parseWorkRfiContracts(map['contractsList'] ?? map['contracts']),
  );
}

List<WorkRfiContractOption> parseWorkRfiContracts(
  dynamic data, {
  String projectId = '',
}) {
  final List<Map<String, dynamic>> rows;
  if (data is Map &&
      (data.containsKey('contractsList') || data.containsKey('contracts'))) {
    final Map<dynamic, dynamic> map = data;
    rows = _rows(
      map['contractsList'] ?? map['contracts'],
      isRecord: _isContract,
    );
  } else {
    rows = _rows(data, isRecord: _isContract);
  }
  final List<WorkRfiContractOption> contracts = <WorkRfiContractOption>[];
  final Set<String> seen = <String>{};
  for (final Map<String, dynamic> row in rows) {
    final WorkRfiContractOption? option = _contractOption(
      row,
      fallbackProjectId: projectId,
    );
    if (option == null || !seen.add(option.id)) {
      continue;
    }
    contracts.add(option);
  }
  return contracts;
}

List<WorkRfiContractOption> workRfiContractsForProject(
  List<WorkRfiContractOption> contracts,
  String projectId,
) {
  return contracts
      .where(
        (WorkRfiContractOption contract) => contract.projectId == projectId,
      )
      .toList(growable: false);
}

List<WorkRfiOption> parseWorkRfiProjectNames(dynamic data) {
  final List<WorkRfiOption> named = _dedupeOptions(<WorkRfiOption>[
    for (final Map<String, dynamic> row in _rows(
      data,
      isRecord: (Map<String, dynamic> row) =>
          row.containsKey('projectId') || row.containsKey('projectName'),
    ))
      if (_labeledOption(row['projectId'], row['projectName'])
          case final WorkRfiOption option)
        option,
  ]);
  if (named.isNotEmpty) {
    return named;
  }
  return parseWorkRfiProjectCatalog(<String, dynamic>{
    'projects': data,
  }).projects;
}

List<WorkRfiContractOption> parseWorkRfiContractNames(
  dynamic data, {
  String projectId = '',
}) {
  final List<Map<String, dynamic>> rows = _rows(
    data,
    isRecord: (Map<String, dynamic> row) =>
        row.containsKey('contractIdFk') || row.containsKey('contractShortName'),
  );
  if (rows.isEmpty) {
    return parseWorkRfiContracts(data, projectId: projectId);
  }
  final List<WorkRfiContractOption> contracts = <WorkRfiContractOption>[];
  final Set<String> seen = <String>{};
  for (final Map<String, dynamic> row in rows) {
    final String id = workRfiIdText(row['contractIdFk']);
    if (id.isEmpty || !seen.add(id)) {
      continue;
    }
    final String shortName = _text(row['contractShortName']);
    contracts.add(
      WorkRfiContractOption(
        id: id,
        label: shortName.isEmpty ? id : shortName,
        projectId: projectId,
      ),
    );
  }
  return contracts;
}

WorkRfiLayerRange? parseWorkRfiLayerRange(dynamic data) {
  final List<Map<String, dynamic>> rows = _rows(
    data,
    isRecord: (Map<String, dynamic> row) =>
        row.containsKey('minLayer') || row.containsKey('maxLayer'),
  );
  if (rows.isEmpty) {
    return null;
  }
  final int? minLayer = _readId(rows.first['minLayer']);
  final int? maxLayer = _readId(rows.first['maxLayer']);
  if (minLayer == null || maxLayer == null) {
    return null;
  }
  return WorkRfiLayerRange(minLayer: minLayer, maxLayer: maxLayer);
}

List<WorkRfiOption> parseWorkRfiStructureTypes(dynamic data) {
  return _dedupeOptions(<WorkRfiOption>[
    for (final Map<String, dynamic> row in _rows(
      data,
      isRecord: (Map<String, dynamic> row) => row.containsKey('structure_type'),
    ))
      if (_sameOption(row['structure_type']) case final WorkRfiOption option)
        option,
  ]);
}

List<WorkRfiOption> parseWorkRfiStructures(dynamic data) {
  return _dedupeOptions(<WorkRfiOption>[
    for (final Map<String, dynamic> row in _rows(
      data,
      isRecord: (Map<String, dynamic> row) =>
          row.containsKey('structure_id') ||
          row.containsKey('strip_chart_structure_id_fk'),
    ))
      if (_labeledOption(
            row['structure_id'],
            row['strip_chart_structure_id_fk'],
          )
          case final WorkRfiOption option)
        option,
  ]);
}

List<WorkRfiOption> parseWorkRfiComponents(dynamic data) {
  return _dedupeOptions(<WorkRfiOption>[
    for (final Map<String, dynamic> row in _rows(
      data,
      isRecord: (Map<String, dynamic> row) =>
          row.containsKey('strip_chart_component') ||
          row.containsKey('component') ||
          row.containsKey('componentName'),
    ))
      if (_componentOption(row) case final WorkRfiOption option) option,
  ]);
}

List<WorkRfiElementOption> parseWorkRfiElements(
  dynamic data, {
  String componentName = '',
  String componentId = '',
}) {
  final List<WorkRfiElementOption> options = <WorkRfiElementOption>[];
  final Set<String> seen = <String>{};
  for (final Map<String, dynamic> row in _rows(
    data,
    isRecord: (Map<String, dynamic> row) =>
        row.containsKey('strip_chart_component_id') ||
        row.containsKey('element') ||
        row.containsKey('elementName') ||
        row.containsKey('id'),
  )) {
    final WorkRfiElementOption? option = _elementOption(
      row,
      fallbackComponentName: componentName,
      fallbackComponentId: componentId,
    );
    if (option == null) {
      continue;
    }
    final String key = '${option.componentName}::${option.id}';
    if (!seen.add(key)) {
      continue;
    }
    options.add(option);
  }
  return options;
}

List<WorkRfiOption> parseWorkRfiActivities(dynamic data) {
  return <WorkRfiOption>[
    for (final WorkRfiActivityOption option in parseWorkRfiActivityOptions(
      data,
    ))
      option.toOption(),
  ];
}

List<WorkRfiActivityOption> parseWorkRfiActivityOptions(dynamic data) {
  final List<WorkRfiActivityOption> options = <WorkRfiActivityOption>[];
  final Set<String> seen = <String>{};
  for (final Map<String, dynamic> row in _rows(
    data,
    isRecord: (Map<String, dynamic> row) =>
        row.containsKey('strip_chart_activity_id') ||
        row.containsKey('strip_chart_activity_name') ||
        row.containsKey('activityId') ||
        row.containsKey('activityName'),
  )) {
    final WorkRfiActivityOption? option = _activityOption(row);
    if (option == null || !seen.add(option.pairKey)) {
      continue;
    }
    options.add(option);
  }
  return options;
}

List<WorkRfiOption> parseWorkRfiDescriptions(dynamic data) {
  final List<WorkRfiOption> options = <WorkRfiOption>[];
  for (final Map<String, dynamic> row in _rows(
    data,
    isRecord: (Map<String, dynamic> row) =>
        row.containsKey('rfiDescription') || row.containsKey('id'),
  )) {
    if (_text(row['rfiDescription']).isEmpty) {
      continue;
    }
    final WorkRfiOption? option = _labeledOption(
      row['id'],
      row['rfiDescription'],
    );
    if (option != null) {
      options.add(option);
    }
  }
  return _dedupeOptions(options);
}

List<WorkRfiOption> parseWorkRfiEnclosures(dynamic data) {
  return _dedupeOptions(<WorkRfiOption>[
    for (final Map<String, dynamic> row in _rows(
      data,
      isRecord: (Map<String, dynamic> row) =>
          row.containsKey('encloserName') ||
          row.containsKey('enclosureName') ||
          row.containsKey('id'),
    ))
      if (_labeledOption(
            row['id'],
            row['encloserName'] ?? row['enclosureName'] ?? row['name'],
          )
          case final WorkRfiOption option)
        option,
  ]);
}

List<WorkRfiOption> parseWorkRfiRepresentatives(dynamic data) {
  return _dedupeOptions(<WorkRfiOption>[
    for (final Map<String, dynamic> row in _rows(
      data,
      extraKeys: const <String>[
        'representatives',
        'users',
        'workRepresentatives',
      ],
      isRecord: (Map<String, dynamic> row) =>
          row.containsKey('userId') ||
          row.containsKey('user_id') ||
          row.containsKey('userName') ||
          row.containsKey('nameOfRepresentative') ||
          row.containsKey('name') ||
          row.containsKey('id'),
    ))
      if (_labeledOption(
            row['userId'] ?? row['user_id'] ?? row['id'],
            row['userName'] ?? row['name'] ?? row['nameOfRepresentative'],
          )
          case final WorkRfiOption option)
        option,
  ]);
}

WorkRfiDetail? parseWorkRfiDetail(dynamic data) {
  final Map<String, dynamic>? map = _detailMap(data);
  if (map == null) {
    return null;
  }
  final WorkRfiDetail detail = WorkRfiDetail(
    id: _readId(map['id']),
    project: _firstText(map, const <String>['project', 'projectId']),
    contract: _text(map['contract']),
    structureType: _text(map['structureType']),
    structure: _firstText(map, const <String>['structure', 'structureId']),
    component: _text(map['component']),
    element: _text(map['element']),
    activity: _text(map['activity']),
    activityList: _idList(map['activityList']),
    rfiDescriptionList: _idList(
      map['rfiDescriptionList'] ?? map['selectedRfiDescriptions'],
    ),
    enclosuresList: _idList(map['enclosuresList'] ?? map['enclosures']),
    rfiRequired: _text(map['rfiRequired']),
    action: _text(map['action']),
    typeOfRfi: _firstText(map, const <String>['typeOfRFI', 'typeOfRfi']),
    userIdOfRepresentative: _firstText(map, const <String>[
      'userIdOfRepresentative',
      'userId',
      'user_id',
    ]),
    nameOfRepresentative: _text(map['nameOfRepresentative']),
    timeOfInspection: _text(map['timeOfInspection']),
    dateOfSubmission: _text(map['dateOfSubmission']),
    dateOfInspection: _text(map['dateOfInspection']),
    progressDate: _firstText(map, const <String>[
      'progressDate',
      'progress_date',
    ]),
    description: _text(map['description']),
    measurements: _measurements(map['measurements']),
    chainageFrom: _firstText(map, const <String>[
      'chainageFrom',
      'fromChainage',
      'chainage_from',
    ]),
    chainageTo: _firstText(map, const <String>[
      'chainageTo',
      'toChainage',
      'chainage_to',
    ]),
    layer: _text(map['layer']),
  );
  if (detail.id == null && detail.project.isEmpty && detail.contract.isEmpty) {
    return null;
  }
  return detail;
}

WorkRfiEditActivities resolveWorkRfiEditActivities({
  required List<WorkRfiOption> options,
  required List<String> activityList,
  required String activityId,
  required List<WorkRfiMeasurementDraft> measurements,
}) {
  final Map<String, WorkRfiOption> byId = <String, WorkRfiOption>{
    for (final WorkRfiOption option in options) option.id: option,
  };
  final List<String> ids = <String>[];
  void addExisting(String id) {
    final String key = id.trim();
    if (key.isEmpty || ids.contains(key) || !byId.containsKey(key)) {
      return;
    }
    ids.add(key);
  }

  for (final String id in activityList) {
    addExisting(id);
  }
  if (activityList.isEmpty) {
    addExisting(activityId);
  }
  for (final WorkRfiMeasurementDraft row in measurements) {
    addExisting(row.activityId);
  }

  WorkRfiMeasurementDraft? savedFor(String id) {
    for (final WorkRfiMeasurementDraft row in measurements) {
      if (row.activityId == id) {
        return row;
      }
    }
    return null;
  }

  final List<WorkRfiOption> selected = <WorkRfiOption>[
    for (final String id in ids) byId[id]!,
  ];
  final List<WorkRfiMeasurementDraft> rows = <WorkRfiMeasurementDraft>[
    for (final String id in ids) _draftForOption(byId[id]!, savedFor(id)),
  ];
  for (final WorkRfiMeasurementDraft row in measurements) {
    final String id = row.activityId.trim();
    if (id.isNotEmpty && byId.containsKey(id)) {
      continue;
    }
    if (id.isEmpty && row.activityName.trim().isEmpty) {
      continue;
    }
    final String key = id.isEmpty ? 'missing-${row.activityName.trim()}' : id;
    if (selected.any((WorkRfiOption option) => option.id == key)) {
      continue;
    }
    final String name = row.activityName.trim().isEmpty
        ? key
        : row.activityName.trim();
    selected.add(WorkRfiOption(id: key, label: name));
    rows.add(
      WorkRfiMeasurementDraft(
        activityId: key,
        activityName: name,
        measurementType: row.measurementType,
        units: row.units,
        length: row.length,
        breadth: row.breadth,
        height: row.height,
        weight: row.weight,
        no: row.no,
      ),
    );
  }
  return WorkRfiEditActivities(selected: selected, rows: rows);
}

DateTime? parseWorkRfiDate(String raw) {
  final String text = raw.trim();
  if (text.isEmpty) {
    return null;
  }
  final RegExpMatch? iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(text);
  if (iso != null) {
    return _date(iso.group(1), iso.group(2), iso.group(3));
  }
  final RegExpMatch? local = RegExp(
    r'^(\d{2})[/-](\d{2})[/-](\d{4})',
  ).firstMatch(text);
  if (local != null) {
    return _date(local.group(3), local.group(2), local.group(1));
  }
  return null;
}

String workRfiApiDate(String raw) {
  final DateTime? date = parseWorkRfiDate(raw);
  if (date == null) {
    return '';
  }
  return _formatApiDate(date);
}

String workRfiDisplayDate(String raw) {
  final DateTime? date = parseWorkRfiDate(raw);
  if (date == null) {
    return '';
  }
  return _formatDisplayDate(date);
}

String workRfiFormatApiDate(DateTime date) {
  return _formatApiDate(date);
}

String workRfiFormatDisplayDate(DateTime date) {
  return _formatDisplayDate(date);
}

String workRfiApiTime(String raw) {
  final String text = raw.trim();
  if (text.isEmpty) {
    return '';
  }
  final RegExpMatch? twelve = RegExp(
    r'^(\d{1,2}):(\d{2})\s*([AP]M)$',
    caseSensitive: false,
  ).firstMatch(text);
  if (twelve != null) {
    final int? hour = int.tryParse(twelve.group(1)!);
    final int? minute = int.tryParse(twelve.group(2)!);
    if (hour == null ||
        minute == null ||
        hour < 1 ||
        hour > 12 ||
        minute > 59) {
      return '';
    }
    final bool pm = twelve.group(3)!.toUpperCase() == 'PM';
    final int normalized = pm ? (hour % 12) + 12 : hour % 12;
    return _formatApiTime(normalized, minute);
  }
  final RegExpMatch? twentyFour = RegExp(
    r'^(\d{1,2}):(\d{2})(?::\d{2})?$',
  ).firstMatch(text);
  if (twentyFour == null) {
    return '';
  }
  final int? hour = int.tryParse(twentyFour.group(1)!);
  final int? minute = int.tryParse(twentyFour.group(2)!);
  if (hour == null || minute == null || hour > 23 || minute > 59) {
    return '';
  }
  return _formatApiTime(hour, minute);
}

String workRfiDisplayTime(String raw) {
  final String api = workRfiApiTime(raw);
  if (api.isEmpty) {
    return '';
  }
  final List<String> parts = api.split(':');
  final int hour = int.parse(parts[0]);
  final String minute = parts[1];
  final String period = hour >= 12 ? 'PM' : 'AM';
  final int hour12 = hour % 12 == 0 ? 12 : hour % 12;
  return '${hour12.toString().padLeft(2, '0')}:$minute $period';
}

String workRfiNumberText(Object? value) {
  if (value == null) {
    return '';
  }
  if (value is num) {
    return _whole(value).toString();
  }
  return _text(value);
}

Map<String, dynamic> _activityPayload(
  WorkRfiMeasurementDraft row, {
  required String structureType,
  required bool editing,
}) {
  final String wireId = workRfiPostedActivityId(
    structureType: structureType,
    activityId: row.activityId,
  );
  final WorkRfiMeasureFields fields = workRfiFieldsFor(row.measurementType);
  final num? total = workRfiTotalQty(
    measurementType: row.measurementType,
    length: row.length,
    breadth: row.breadth,
    height: row.height,
    weight: row.weight,
    no: row.no,
    totalQty: row.totalQty,
  );
  final String key = row.rowKey.isEmpty ? wireId : row.rowKey;
  return <String, dynamic>{
    'key': key,
    'id': wireId,
    'activityId': wireId,
    'activity': wireId,
    'activityName': row.activityName,
    'component': row.component,
    'element': row.element,
    'description': row.description,
    'measurementType': row.measurementType,
    'units': row.units,
    'length': _measureValue(
      row.length,
      enabled: fields.length,
      asNumber: editing,
    ),
    'breadth': _measureValue(
      row.breadth,
      enabled: fields.breadth,
      asNumber: editing,
    ),
    'height': _measureValue(
      row.height,
      enabled: fields.height,
      asNumber: editing,
    ),
    'weight': _measureValue(
      row.weight,
      enabled: fields.weight,
      asNumber: editing,
    ),
    'no': _measureValue(row.no, enabled: fields.no, asNumber: editing),
    'totalQty': total ?? '',
  };
}

/// A measurement factor as posted: the web form sends the typed text ("5"),
/// edit sends a JSON number. Disabled or invalid factors are an empty string.
Object _measureValue(
  String raw, {
  required bool enabled,
  required bool asNumber,
}) {
  if (!enabled) {
    return '';
  }
  final String text = raw.trim();
  if (text.isEmpty) {
    return '';
  }
  final num? parsed = num.tryParse(text);
  if (parsed == null) {
    return '';
  }
  return asNumber ? _whole(parsed) : text;
}

num _whole(num value) {
  if (value is int) {
    return value;
  }
  if (value == value.roundToDouble()) {
    return value.toInt();
  }
  return value;
}

WorkRfiMeasurementDraft _draftForOption(
  WorkRfiOption option,
  WorkRfiMeasurementDraft? saved,
) {
  if (saved == null) {
    return WorkRfiMeasurementDraft(
      activityId: option.id,
      activityName: option.label,
    );
  }
  final String type = workRfiMeasurementTypes.contains(saved.measurementType)
      ? saved.measurementType
      : '';
  final List<String> units = workRfiUnitsFor(type);
  return WorkRfiMeasurementDraft(
    activityId: option.id,
    activityName: option.label,
    key: saved.key.isEmpty ? option.id : saved.key,
    component: saved.component,
    element: saved.element,
    description: saved.description,
    measurementType: type,
    units: units.contains(saved.units)
        ? saved.units
        : units.length == 1
        ? units.first
        : '',
    length: saved.length,
    breadth: saved.breadth,
    height: saved.height,
    weight: saved.weight,
    no: saved.no,
    totalQty: workRfiFieldsFor(type).totalQty && saved.totalQty.trim().isEmpty
        // Percent rows saved before Total Qty was typed kept the value in No.
        ? saved.no
        : saved.totalQty,
  );
}

List<WorkRfiMeasurementDraft> _measurements(Object? value) {
  return <WorkRfiMeasurementDraft>[
    for (final Map<String, dynamic> row in _rows(
      value,
      isRecord: (Map<String, dynamic> row) =>
          row.containsKey('measurementType') ||
          row.containsKey('activityIdFk') ||
          row.containsKey('activityName') ||
          row.containsKey('totalQty') ||
          row.containsKey('noOfItems'),
    ))
      WorkRfiMeasurementDraft(
        activityId: _firstText(row, const <String>[
          'activityIdFk',
          'activityId',
          'activity',
        ]),
        activityName: _text(row['activityName']),
        key: _text(row['key']),
        component: _text(row['component']),
        element: _text(row['element']),
        description: _text(row['description']),
        measurementType: _text(row['measurementType']),
        units: _text(row['units']),
        length: workRfiNumberText(row['length']),
        breadth: workRfiNumberText(row['breadth']),
        height: workRfiNumberText(row['height']),
        weight: workRfiNumberText(row['weight']),
        no: workRfiNumberText(row['noOfItems'] ?? row['no']),
        totalQty: workRfiNumberText(row['totalQty'] ?? row['totalQuantity']),
      ),
  ];
}

WorkRfiOption? _componentOption(Map<String, dynamic> row) {
  final String label = _firstText(row, const <String>[
    'component',
    'componentName',
    'strip_chart_component',
    'name',
  ]);
  final String id = _firstText(row, const <String>[
    'id',
    'componentId',
    'strip_chart_component_id_fk',
  ]);
  if (id.isNotEmpty) {
    return WorkRfiOption(id: id, label: label.isEmpty ? id : label);
  }
  if (label.isEmpty) {
    return null;
  }
  return WorkRfiOption(id: label, label: label);
}

WorkRfiElementOption? _elementOption(
  Map<String, dynamic> row, {
  required String fallbackComponentName,
  required String fallbackComponentId,
}) {
  final String label = _firstText(row, const <String>[
    'element',
    'elementName',
    'strip_chart_component_id',
    'name',
  ]);
  final String id = _firstText(row, const <String>[
    'id',
    'elementId',
    'strip_chart_component_id_fk',
  ]);
  final String resolvedId = id.isEmpty ? label : id;
  if (resolvedId.isEmpty) {
    return null;
  }
  final String componentName = _firstText(row, const <String>[
    'component',
    'componentName',
    'strip_chart_component',
  ]);
  final String componentId = _firstText(row, const <String>[
    'componentId',
    'strip_chart_component_id_fk',
  ]);
  return WorkRfiElementOption(
    id: resolvedId,
    label: label.isEmpty ? resolvedId : label,
    componentName: componentName.isEmpty
        ? fallbackComponentName
        : componentName,
    componentId: componentId.isEmpty ? fallbackComponentId : componentId,
  );
}

WorkRfiActivityOption? _activityOption(Map<String, dynamic> row) {
  final String id = _firstText(row, const <String>[
    'activityId',
    'strip_chart_activity_id',
    'id',
  ]);
  final String label = _firstText(row, const <String>[
    'activityName',
    'strip_chart_activity_name',
    'name',
  ]);
  if (id.isEmpty && label.isEmpty) {
    return null;
  }
  final String resolvedId = id.isEmpty ? label : id;
  final String resolvedLabel = label.isEmpty ? resolvedId : label;
  return WorkRfiActivityOption(
    id: resolvedId,
    label: resolvedLabel,
    component: _text(row['component']),
    element: _text(row['element']),
  );
}

Map<String, dynamic>? _detailMap(dynamic data) {
  if (data is! Map) {
    return null;
  }
  final Map<String, dynamic> map = Map<String, dynamic>.from(data);
  if (map.isEmpty) {
    return null;
  }
  final bool looksLikeDetail =
      map.containsKey('project') ||
      map.containsKey('id') ||
      map.containsKey('rfiRequired') ||
      map.containsKey('measurements');
  if (looksLikeDetail) {
    return map;
  }
  for (final String key in const <String>['data', 'result', 'content']) {
    final Map<String, dynamic>? nested = _detailMap(map[key]);
    if (nested != null) {
      return nested;
    }
  }
  return null;
}

List<Map<String, dynamic>> _rows(
  dynamic data, {
  bool Function(Map<String, dynamic> map)? isRecord,
  List<String> extraKeys = const <String>[],
}) {
  if (data == null) {
    return <Map<String, dynamic>>[];
  }
  if (data is List) {
    return <Map<String, dynamic>>[
      for (final Object? item in data)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }
  if (data is Map) {
    final Map<String, dynamic> map = Map<String, dynamic>.from(data);
    if (map.isEmpty) {
      return <Map<String, dynamic>>[];
    }
    if (isRecord != null && isRecord(map)) {
      return <Map<String, dynamic>>[map];
    }
    for (final String key in <String>[
      ...extraKeys,
      'data',
      'result',
      'content',
      'list',
      'records',
      'items',
      'response',
    ]) {
      final Object? nested = map[key];
      if (nested is List || nested is Map) {
        return _rows(nested, isRecord: isRecord, extraKeys: extraKeys);
      }
    }
    if (isRecord == null) {
      return <Map<String, dynamic>>[map];
    }
    return <Map<String, dynamic>>[];
  }
  return <Map<String, dynamic>>[];
}

bool _isContract(Map<String, dynamic> row) {
  return row.containsKey('contract_id') ||
      row.containsKey('contract_short_name') ||
      row.containsKey('contract_name');
}

WorkRfiOption? _projectOption(Map<String, dynamic> row) {
  final String id = _firstText(row, const <String>[
    'project_id_fk',
    'projectId',
    'project_id',
    'id',
  ]);
  if (id.isEmpty) {
    return null;
  }
  final String name = _firstText(row, const <String>[
    'project_name',
    'projectName',
    'name',
  ]);
  return WorkRfiOption(id: id, label: name.isEmpty ? id : name);
}

WorkRfiContractOption? _contractOption(
  Map<String, dynamic> row, {
  required String fallbackProjectId,
}) {
  final String id = _firstText(row, const <String>[
    'contract_id',
    'contractId',
    'id',
  ]);
  if (id.isEmpty) {
    return null;
  }
  final String shortName = _text(row['contract_short_name']);
  final String name = _firstText(row, const <String>[
    'contract_name',
    'contractName',
  ]);
  final String label = shortName.isNotEmpty
      ? shortName
      : name.isNotEmpty
      ? name
      : id;
  final String projectId = _firstText(row, const <String>[
    'project_id_fk',
    'projectId',
    'project_id',
  ]);
  return WorkRfiContractOption(
    id: id,
    label: label,
    projectId: projectId.isEmpty ? fallbackProjectId : projectId,
  );
}

WorkRfiOption? _sameOption(Object? value) {
  final String text = workRfiIdText(value);
  if (text.isEmpty) {
    return null;
  }
  return WorkRfiOption(id: text, label: text);
}

WorkRfiOption? _labeledOption(Object? idValue, Object? labelValue) {
  final String id = workRfiIdText(idValue);
  if (id.isEmpty) {
    return null;
  }
  final String label = _text(labelValue);
  return WorkRfiOption(id: id, label: label.isEmpty ? id : label);
}

List<WorkRfiOption> _dedupeOptions(List<WorkRfiOption> options) {
  final Set<String> seen = <String>{};
  return <WorkRfiOption>[
    for (final WorkRfiOption option in options)
      if (option.id.isNotEmpty && seen.add(option.id)) option,
  ];
}

List<String> _idList(Object? value) {
  if (value is List) {
    return <String>[
      for (final Object? item in value)
        if (workRfiIdText(item).isNotEmpty) workRfiIdText(item),
    ];
  }
  final String one = workRfiIdText(value);
  if (one.isEmpty) {
    return <String>[];
  }
  return <String>[one];
}

String workRfiIdText(Object? value) {
  if (value == null) {
    return '';
  }
  if (value is num) {
    return _whole(value).toString();
  }
  return _text(value);
}

String _firstText(Map<String, dynamic> json, List<String> keys) {
  for (final String key in keys) {
    final String text = key == 'id'
        ? workRfiIdText(json[key])
        : _text(json[key]);
    if (text.isNotEmpty) {
      return key == 'structure' ||
              key == 'structureId' ||
              key == 'activity' ||
              key == 'activityIdFk' ||
              key == 'activityId' ||
              key == 'project' ||
              key == 'projectId' ||
              key.endsWith('Id') ||
              key.endsWith('_id') ||
              key.endsWith('_fk') ||
              key == 'id'
          ? workRfiIdText(json[key])
          : text;
    }
  }
  return '';
}

int? _readId(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value.trim());
  }
  return null;
}

String _text(Object? value) {
  if (value == null) {
    return '';
  }
  final String text = value.toString().trim();
  if (text.isEmpty || text.toLowerCase() == 'null') {
    return '';
  }
  return text;
}

DateTime? _date(String? year, String? month, String? day) {
  final int? y = int.tryParse(year ?? '');
  final int? m = int.tryParse(month ?? '');
  final int? d = int.tryParse(day ?? '');
  if (y == null ||
      m == null ||
      d == null ||
      m < 1 ||
      m > 12 ||
      d < 1 ||
      d > 31) {
    return null;
  }
  final DateTime date = DateTime(y, m, d);
  if (date.year != y || date.month != m || date.day != d) {
    return null;
  }
  return date;
}

String _formatApiDate(DateTime date) {
  final String year = date.year.toString().padLeft(4, '0');
  final String month = date.month.toString().padLeft(2, '0');
  final String day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String _formatDisplayDate(DateTime date) {
  final String day = date.day.toString().padLeft(2, '0');
  final String month = date.month.toString().padLeft(2, '0');
  final String year = date.year.toString().padLeft(4, '0');
  return '$day/$month/$year';
}

String _formatApiTime(int hour, int minute) {
  return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}
