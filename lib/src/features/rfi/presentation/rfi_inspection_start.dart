import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_reads.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_store.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/features/auth/domain/entities/auth_session.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_inspection_flow_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_inspection_access.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_inspection_row.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/pages/rfi_inspection_flow_page.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/providers/rfi_inspection_flow_provider.dart';

/// Opens the inspection flow. Returns `true` when the flow pops after a
/// successful submit/draft so callers can refresh their lists.
Future<bool> startRfiInspectionFlow({
  required BuildContext context,
  required WidgetRef ref,
  required RfiInspectionRow row,
  required bool offline,
}) async {
  return _openInspectionFlow(
    context: context,
    ref: ref,
    row: row,
    offline: offline,
    viewOnly: false,
  );
}

/// Opens RFI Inspection Step 2 read-only (web "View Details").
Future<void> openRfiInspectionViewDetails({
  required BuildContext context,
  required WidgetRef ref,
  required RfiInspectionRow row,
}) async {
  await _openInspectionFlow(
    context: context,
    ref: ref,
    row: row,
    offline: false,
    viewOnly: true,
  );
}

Future<bool> _openInspectionFlow({
  required BuildContext context,
  required WidgetRef ref,
  required RfiInspectionRow row,
  required bool offline,
  required bool viewOnly,
}) async {
  final int? rfiId = row.id;
  if (rfiId == null) {
    await AppDialog.show(
      context,
      variant: AppDialogVariant.error,
      title: viewOnly ? 'Unable to open' : 'Unable to start',
      message: 'RFI id is missing for this row.',
    );
    return false;
  }

  final String category = row.rfiCategory.trim();
  if (category.isEmpty) {
    await AppDialog.show(
      context,
      variant: AppDialogVariant.error,
      title: viewOnly ? 'Unable to open' : 'Unable to start',
      message: 'RFI category is missing for this row.',
    );
    return false;
  }

  final RfiInspectionFlowRemoteDataSource source =
      ref.read(rfiInspectionFlowRemoteDataSourceProvider);

  try {
    if (ref.read(offlineModeProvider)) {
      final RfiInspectionAccess access = await OfflineReads.inspectionAccess(
        ref.read,
        category,
      );
      if (!context.mounted) {
        return false;
      }
      if (!access.hasAccess) {
        await AppDialog.show(
          context,
          variant: AppDialogVariant.error,
          title: 'Access denied',
          message: access.message.isEmpty
              ? 'You do not have access to start this inspection.'
              : access.message,
        );
        return false;
      }
      try {
        await OfflineReads.inspectionDetails(ref.read, rfiId);
      } on Object {
        if (!context.mounted) {
          return false;
        }
        await AppDialog.show(
          context,
          variant: AppDialogVariant.error,
          title: 'Not in the last sync',
          message: 'Download this RFI while online, then turn on offline mode.',
        );
        return false;
      }
      if (!context.mounted) {
        return false;
      }
      final bool? changed = await context.pushNamed<bool>(
        RfiInspectionFlowPage.routeName,
        extra: RfiInspectionFlowArgs(
          rfiId: rfiId,
          rfiCategory: category,
          offline: true,
          viewOnly: viewOnly,
        ),
      );
      return changed == true;
    }

    final RfiInspectionAccess access = await source.fetchAccess(category);
    if (!context.mounted) {
      return false;
    }
    if (!access.hasAccess) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Access denied',
        message: access.message.isEmpty
            ? (viewOnly
                  ? 'You do not have access to view this inspection.'
                  : 'You do not have access to start this inspection.')
            : access.message,
      );
      return false;
    }

    if (!viewOnly) {
      final AuthSession? session =
          ref.read(authControllerProvider).valueOrNull;
      final String userId = session?.userId.trim() ?? '';
      if (userId.isEmpty) {
        await AppDialog.show(
          context,
          variant: AppDialogVariant.error,
          title: 'Unable to start',
          message: 'Logged-in user id is missing.',
        );
        return false;
      }

      final RfiUserSignature signature =
          await source.checkUserSignature(userId);
      if (!context.mounted) {
        return false;
      }
      if (!signature.exists) {
        await AppDialog.show(
          context,
          variant: AppDialogVariant.error,
          title: 'Signature required',
          message:
              'Signature not found. Please upload your e-sign signature from the '
              'web application, then start the inspection again.',
        );
        return false;
      }
    }

    await source.fetchDetails(rfiId);
    if (!context.mounted) {
      return false;
    }

    final bool? changed = await context.pushNamed<bool>(
      RfiInspectionFlowPage.routeName,
      extra: RfiInspectionFlowArgs(
        rfiId: rfiId,
        rfiCategory: category,
        offline: offline,
        viewOnly: viewOnly,
      ),
    );
    return changed == true;
  } on Object catch (error) {
    if (!context.mounted) {
      return false;
    }
    await AppDialog.show(
      context,
      variant: AppDialogVariant.error,
      title: viewOnly
          ? 'Unable to open inspection'
          : 'Unable to start inspection',
      message: error is DioException
          ? userFriendlyErrorMessage(error)
          : error.toString(),
    );
    return false;
  }
}
