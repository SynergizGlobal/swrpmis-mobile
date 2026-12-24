import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_user_role.dart';

/// Actions offered on an RFI Log row, matching the web Action menu.
enum RfiLogRowAction {
  reopenRfi('Reopen RFI'),
  uploadAttachments('Upload Attachments');

  const RfiLogRowAction(this.menuLabel);

  final String menuLabel;
}

/// Builds the log Action menu. Reopen needs both `/rfi/reopen-access` and
/// the existing role/status/`canReopenRfi` rules.
List<RfiLogRowAction> rfiLogRowActions({
  required RfiUserRole role,
  required String status,
  required bool canReopenAccess,
  String rfiCategory = '',
  String isRfiRequired = '',
}) {
  final List<RfiLogRowAction> actions = <RfiLogRowAction>[];
  if (canReopenAccess &&
      role.canReopenRfi(
        status: status,
        rfiCategory: rfiCategory,
        isRfiRequired: isRfiRequired,
      )) {
    actions.add(RfiLogRowAction.reopenRfi);
  }
  if (role.canUploadAttachments(status)) {
    actions.add(RfiLogRowAction.uploadAttachments);
  }
  return actions;
}
