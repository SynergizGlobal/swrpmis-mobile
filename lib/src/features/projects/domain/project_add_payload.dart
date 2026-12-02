import 'package:swr_pmis_mobile/src/features/projects/domain/project_form.dart';

class ProjectBlockSectionInput {
  const ProjectBlockSectionInput({
    this.name = '',
    this.fromChainage = '',
    this.toChainage = '',
    this.commissioningDate,
  });

  final String name;
  final String fromChainage;
  final String toChainage;
  final String? commissioningDate;
}

class ProjectCompletionCostInput {
  const ProjectCompletionCostInput({
    this.date,
    this.estimatedCost = '',
    this.revisedDate,
  });

  final DateTime? date;
  final String estimatedCost;
  final DateTime? revisedDate;
}

class ProjectAddPayloadInput {
  const ProjectAddPayloadInput({
    required this.projectName,
    required this.planHeadNumber,
    required this.projectStatus,
    required this.projectTypeId,
    required this.railwayZone,
    required this.sanctionedYear,
    required this.sanctionedAmount,
    required this.sanctionedCommissioningDate,
    this.pbItemNumber = '',
    this.actualCompletionCost,
    this.actualCompletionDate,
    this.benefits = '',
    this.remarks = '',
    this.divisionId = '',
    this.sectionId = '',
    this.fromChainage,
    this.toChainage,
    this.proposedLength = '',
    this.blockSections = const <ProjectBlockSectionInput>[],
    this.completionCosts = const <ProjectCompletionCostInput>[],
    this.projectId,
  });

  final String projectName;
  final String planHeadNumber;
  final String projectStatus;
  final String projectTypeId;
  final String railwayZone;
  final String sanctionedYear;
  final num? sanctionedAmount;
  final DateTime? sanctionedCommissioningDate;
  final String pbItemNumber;
  final num? actualCompletionCost;
  final DateTime? actualCompletionDate;
  final String benefits;
  final String remarks;
  final String divisionId;
  final String sectionId;
  final num? fromChainage;
  final num? toChainage;
  final String proposedLength;
  final List<ProjectBlockSectionInput> blockSections;
  final List<ProjectCompletionCostInput> completionCosts;
  final String? projectId;
}

String? projectNullableString(String raw) {
  final String text = raw.trim();
  return text.isEmpty ? null : text;
}

Map<String, dynamic> buildProjectAddRequestBody(ProjectAddPayloadInput input) {
  final List<String> blockNames = <String>[];
  final List<String> blockFrom = <String>[];
  final List<String> blockTo = <String>[];
  final List<dynamic> blockDates = <dynamic>[];
  for (final ProjectBlockSectionInput block in input.blockSections) {
    final String name = block.name.trim();
    final String from = block.fromChainage.trim();
    final String to = block.toChainage.trim();
    if (name.isEmpty && from.isEmpty && to.isEmpty) {
      continue;
    }
    blockNames.add(name);
    blockFrom.add(from);
    blockTo.add(to);
    blockDates.add(_blockCommissioningDateValue(block.commissioningDate));
  }

  final List<dynamic> completionDates = <dynamic>[];
  final List<dynamic> estimatedCosts = <dynamic>[];
  final List<dynamic> revisedDates = <dynamic>[];
  for (final ProjectCompletionCostInput cost in input.completionCosts) {
    final String estimated = cost.estimatedCost.trim();
    if (cost.date == null && estimated.isEmpty && cost.revisedDate == null) {
      continue;
    }
    completionDates.add(
      cost.date == null ? null : formatProjectApiDate(cost.date),
    );
    estimatedCosts.add(parseProjectNumber(estimated));
    revisedDates.add(
      cost.revisedDate == null
          ? null
          : formatProjectApiDate(cost.revisedDate),
    );
  }
  if (completionDates.isEmpty) {
    completionDates.add(null);
    estimatedCosts.add(null);
    revisedDates.add(null);
  }

  final Map<String, dynamic> body = <String, dynamic>{
    'project_name': input.projectName.trim(),
    'plan_head_number': input.planHeadNumber.trim(),
    'project_status': input.projectStatus.trim(),
    'project_type_id': input.projectTypeId.trim(),
    'railway_zone': input.railwayZone.trim(),
    'pb_item_number': projectNullableString(input.pbItemNumber),
    'sanctioned_year': input.sanctionedYear.trim(),
    'sanctioned_amount': input.sanctionedAmount,
    'sanctioned_commissioning_date':
        formatProjectApiDate(input.sanctionedCommissioningDate),
    'actual_completion_cost': input.actualCompletionCost,
    'actual_completion_date': input.actualCompletionDate == null
        ? null
        : formatProjectApiDate(input.actualCompletionDate),
    'benefits': projectNullableString(input.benefits),
    'remarks': projectNullableString(input.remarks),
    'division_id': projectNullableString(input.divisionId),
    'section_id': projectNullableString(input.sectionId),
    'from_chainage': input.fromChainage,
    'to_chainage': input.toChainage,
    'proposed_length': projectNullableString(input.proposedLength),
    'block_section_names': blockNames,
    'block_from_chainages': blockFrom,
    'block_to_chainages': blockTo,
    'block_commissioning_dates': blockDates.isEmpty
        ? <dynamic>[null]
        : blockDates,
    'completion_dates': completionDates,
    'estimated_completion_costs': estimatedCosts,
    'revised_completion_dates': revisedDates,
    'financial_years': <dynamic>[null],
    'railways': <dynamic>[null],
    'pink_book_item_numbers': <dynamic>[null],
  };
  final String? projectId = input.projectId?.trim();
  if (projectId != null && projectId.isNotEmpty) {
    body['project_id'] = projectId;
  }
  return body;
}

dynamic _blockCommissioningDateValue(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return null;
  }
  final DateTime? parsed = parseProjectFormDate(raw);
  if (parsed != null) {
    return formatProjectApiDate(parsed);
  }
  return raw.trim();
}