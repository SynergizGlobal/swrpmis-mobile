import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/core/network/dio_client.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_parse.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/work_rfi_form.dart';

final activityRegisterRemoteDataSourceProvider =
    Provider<ActivityRegisterRemoteDataSource>((ref) {
      return ActivityRegisterRemoteDataSource(ref.watch(dioProvider));
    });

class ActivityRegisterRemoteDataSource {
  ActivityRegisterRemoteDataSource(this._dio);

  final Dio _dio;

  Future<ActivityRegisterPermissions> fetchPermissions() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.activityRegisterPermissionsPath,
    );
    return parseActivityRegisterPermissions(response.data);
  }

  Future<List<ActivityRegisterContract>> fetchContracts() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.activityRegisterContractsPath,
    );
    return parseActivityRegisterContracts(response.data);
  }

  Future<List<ActivityRegisterOption>> fetchStructureTypes(
    String contractId,
  ) async {
    final Response<dynamic> response = await _dio.post<dynamic>(
      ApiConstants.structureTypesInActivitiesPath,
      data: <String, dynamic>{'contract_id_fk': contractId},
    );
    return <ActivityRegisterOption>[
      for (final WorkRfiOption option in parseWorkRfiStructureTypes(
        response.data,
      ))
        ActivityRegisterOption(id: option.id, label: option.label),
    ];
  }

  Future<List<ActivityRegisterOption>> fetchStructures({
    required String contractId,
    required String structureType,
  }) async {
    final Response<dynamic> response = await _dio.post<dynamic>(
      ApiConstants.activitiesUpdateStructuresPath,
      data: <String, dynamic>{
        'contract_id_fk': contractId,
        'structure_type_fk': structureType,
      },
    );
    // Activity Register `/activities` expects the structure display name
    // (strip_chart_structure_id_fk), not an internal structure id.
    return <ActivityRegisterOption>[
      for (final WorkRfiOption option in parseWorkRfiStructures(response.data))
        ActivityRegisterOption(
          id: option.label.isNotEmpty ? option.label : option.id,
          label: option.label.isNotEmpty ? option.label : option.id,
        ),
    ];
  }

  Future<List<ActivityRow>> fetchActivities({
    required String contractId,
    String structureType = '',
    String structure = '',
  }) async {
    final Map<String, dynamic> query = <String, dynamic>{
      'contractId': contractId.trim(),
    };
    final String type = structureType.trim();
    final String structureName = structure.trim();
    if (type.isNotEmpty) {
      query['structureType'] = type;
    }
    if (structureName.isNotEmpty) {
      query['structure'] = structureName;
    }
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.activityRegisterActivitiesPath,
      queryParameters: query,
    );
    return parseActivityRegisterActivities(response.data);
  }

  Future<ActivityRow> fetchActivity(int activityId) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.activityRegisterActivityPath(activityId),
    );
    return parseActivityRegisterActivity(response.data);
  }

  Future<List<ActivityLinkedRfi>> fetchLinkedRfis(int activityId) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.activityRegisterActivityRfisPath(activityId),
    );
    return parseActivityRegisterLinkedRfis(response.data);
  }

  Future<List<ActivityRevision>> fetchRevisions(int activityId) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.activityRegisterActivityRevisionsPath(activityId),
    );
    return parseActivityRegisterRevisions(response.data);
  }

  Future<List<String>> fetchUnits() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.activityRegisterUnitsPath,
    );
    return parseActivityRegisterUnits(response.data);
  }

  Future<ActivityRow> updateActivity({
    required int activityId,
    required ActivityEditDraft draft,
  }) async {
    final Response<dynamic> response = await _dio.put<dynamic>(
      ApiConstants.activityRegisterActivityPath(activityId),
      data: draft.toJson(),
    );
    return parseActivityRegisterActivity(response.data);
  }

  Future<String> deleteActivity({
    required int activityId,
    required String reason,
  }) async {
    final Response<dynamic> response = await _dio.post<dynamic>(
      ApiConstants.activityRegisterDeletePath(activityId),
      data: <String, dynamic>{'reason': reason.trim()},
    );
    return parseActivityRegisterMessage(
      response.data,
      fallback: 'Activity deleted successfully',
    );
  }

  Future<List<ActivityClearableRfi>> fetchClearableRfis(int activityId) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.activityRegisterClearableRfisPath(activityId),
    );
    return parseActivityRegisterClearableRfis(response.data);
  }

  Future<String> clearActuals({
    required int activityId,
    required ActivityClearType clearType,
    required List<String> keys,
    required String reason,
  }) async {
    final Response<dynamic> response = await _dio.post<dynamic>(
      ApiConstants.activityRegisterClearActualsPath(activityId),
      data: <String, dynamic>{
        'clearType': clearType == ActivityClearType.full ? 'FULL' : 'PARTIAL',
        'keys': clearType == ActivityClearType.full
            ? <String>[]
            : keys.map((String key) => key.trim()).toList(growable: false),
        'reason': reason.trim(),
      },
    );
    return parseActivityRegisterMessage(
      response.data,
      fallback: 'Actuals cleared successfully',
    );
  }
}
