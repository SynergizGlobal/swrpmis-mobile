import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/widgets/paged_table_column.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_labels.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';

enum ActivityRegisterAction { view, edit, revisions, delete, clearActuals }

class ActivityRegisterTableColumn {
  const ActivityRegisterTableColumn({
    required this.label,
    required this.minWidth,
    required this.read,
    this.buildCell,
  });

  final String label;
  final double minWidth;
  final String Function(ActivityRow row) read;
  final Widget Function(BuildContext context, ActivityRow row)? buildCell;
}

List<ActivityRegisterTableColumn> activityRegisterTableColumns({
  required ActivityRegisterPermissions permissions,
  required void Function(ActivityRow row, ActivityRegisterAction action)
  onAction,
}) {
  return <ActivityRegisterTableColumn>[
    const ActivityRegisterTableColumn(
      label: 'S. No.',
      minWidth: 56,
      read: _serialPlaceholder,
    ),
    ActivityRegisterTableColumn(
      label: 'Task Code',
      minWidth: 180,
      read: (ActivityRow row) => row.taskCode,
      buildCell: (BuildContext context, ActivityRow row) {
        return _LinkCell(
          label: row.taskCode.isEmpty ? '—' : row.taskCode,
          onTap: () => onAction(row, ActivityRegisterAction.view),
        );
      },
    ),
    const ActivityRegisterTableColumn(
      label: 'Component',
      minWidth: 120,
      read: _component,
    ),
    const ActivityRegisterTableColumn(
      label: 'Component Id',
      minWidth: 120,
      read: _componentId,
    ),
    const ActivityRegisterTableColumn(
      label: 'Activity Name',
      minWidth: 160,
      read: _activityName,
    ),
    const ActivityRegisterTableColumn(label: 'Unit', minWidth: 64, read: _unit),
    ActivityRegisterTableColumn(
      label: 'Current Scope',
      minWidth: 96,
      read: (ActivityRow row) => activityRegisterQuantityLabel(row.scope),
    ),
    ActivityRegisterTableColumn(
      label: 'BL Start',
      minWidth: 100,
      read: (ActivityRow row) => activityRegisterDisplayDate(row.baselineStart),
    ),
    ActivityRegisterTableColumn(
      label: 'BL Finish',
      minWidth: 100,
      read: (ActivityRow row) =>
          activityRegisterDisplayDate(row.baselineFinish),
    ),
    ActivityRegisterTableColumn(
      label: 'Exp. Start',
      minWidth: 100,
      read: (ActivityRow row) => activityRegisterDisplayDate(row.expectedStart),
    ),
    ActivityRegisterTableColumn(
      label: 'Exp. Finish',
      minWidth: 100,
      read: (ActivityRow row) =>
          activityRegisterDisplayDate(row.expectedFinish),
    ),
    ActivityRegisterTableColumn(
      label: 'Last Updated On',
      minWidth: 132,
      read: (ActivityRow row) =>
          activityRegisterDisplayDateTime(row.lastUpdatedOn),
    ),
    ActivityRegisterTableColumn(
      label: 'Status',
      minWidth: 88,
      read: (ActivityRow row) => row.status,
      buildCell: (BuildContext context, ActivityRow row) {
        return _StatusChip(label: row.status.isEmpty ? '—' : row.status);
      },
    ),
    ActivityRegisterTableColumn(
      label: 'Actions',
      minWidth: 72,
      read: (_) => '',
      buildCell: (BuildContext context, ActivityRow row) {
        return _RowActions(
          row: row,
          permissions: permissions,
          onAction: onAction,
        );
      },
    ),
  ];
}

String _serialPlaceholder(ActivityRow row) => '';

String _component(ActivityRow row) =>
    row.component.isEmpty ? '—' : row.component;

String _componentId(ActivityRow row) =>
    row.componentId.isEmpty ? '—' : row.componentId;

String _activityName(ActivityRow row) =>
    row.activityName.isEmpty ? '—' : row.activityName;

String _unit(ActivityRow row) => row.unit.isEmpty ? '—' : row.unit;

class ActivityRegisterTable extends StatelessWidget {
  const ActivityRegisterTable({
    super.key,
    required this.rows,
    required this.columns,
    this.startSerial = 0,
    this.emptyMessage = 'No activities found.',
  });

  final List<ActivityRow> rows;
  final List<ActivityRegisterTableColumn> columns;
  final int startSerial;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final double width = columns.fold<double>(
      0,
      (double sum, ActivityRegisterTableColumn col) => sum + col.minWidth,
    );
    final ThemeData theme = Theme.of(context);
    final AppPalette palette = AppPalette.of(context);
    return TableScrollFrame(
      width: math.max(width, MediaQuery.sizeOf(context).width),
      header: _HeaderRow(columns: columns),
      itemCount: rows.isEmpty ? 1 : rows.length,
      itemBuilder: (BuildContext context, int index) {
        if (rows.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
            child: Text(
              emptyMessage,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: palette.mutedText,
              ),
            ),
          );
        }
        final ActivityRow row = rows[index];
        final bool striped = index.isOdd;
        final int serial = startSerial + index + 1;
        return ColoredBox(
          color: striped
              ? palette.borderSubtle.withValues(alpha: 0.35)
              : Colors.transparent,
          child: SizedBox(
            height: 44,
            child: Row(
              children: <Widget>[
                for (final ActivityRegisterTableColumn column in columns)
                  SizedBox(
                    width: column.minWidth,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: column.label == 'S. No.'
                          ? Text(
                              '$serial',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                height: 1.25,
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          : column.buildCell?.call(context, row) ??
                                Text(
                                  column.read(row),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    height: 1.25,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.columns});

  final List<ActivityRegisterTableColumn> columns;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppPalette palette = AppPalette.of(context);
    return ColoredBox(
      color: palette.kpiFill,
      child: SizedBox(
        height: 40,
        child: Row(
          children: <Widget>[
            for (final ActivityRegisterTableColumn column in columns)
              SizedBox(
                width: column.minWidth,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    column.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: palette.mutedText,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LinkCell extends StatelessWidget {
  const _LinkCell({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
          foregroundColor: AppTheme.brandPrimary,
        ),
        child: Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700, height: 1.25),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final AppPalette palette = AppPalette.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? const Color(0x3322C55E) : const Color(0xFFDCFCE7),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          child: Text(
            label,
            style: TextStyle(
              color: dark ? const Color(0xFF86EFAC) : palette.success,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

class _RowActions extends StatelessWidget {
  const _RowActions({
    required this.row,
    required this.permissions,
    required this.onAction,
  });

  final ActivityRow row;
  final ActivityRegisterPermissions permissions;
  final void Function(ActivityRow row, ActivityRegisterAction action) onAction;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: PopupMenuButton<ActivityRegisterAction>(
        tooltip: 'Actions',
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.more_vert_rounded, size: 20),
        onSelected: (ActivityRegisterAction action) => onAction(row, action),
        itemBuilder: (BuildContext context) {
          // Web order: View, Edit, See Revisions, Delete, Clear Actuals.
          return <PopupMenuEntry<ActivityRegisterAction>>[
            const PopupMenuItem<ActivityRegisterAction>(
              value: ActivityRegisterAction.view,
              child: _ActionTile(
                icon: Icons.visibility_outlined,
                label: 'View',
              ),
            ),
            if (permissions.canEdit)
              const PopupMenuItem<ActivityRegisterAction>(
                value: ActivityRegisterAction.edit,
                child: _ActionTile(icon: Icons.edit_outlined, label: 'Edit'),
              ),
            const PopupMenuItem<ActivityRegisterAction>(
              value: ActivityRegisterAction.revisions,
              child: _ActionTile(
                icon: Icons.history_rounded,
                label: 'See Revisions',
              ),
            ),
            if (permissions.canDelete)
              PopupMenuItem<ActivityRegisterAction>(
                value: ActivityRegisterAction.delete,
                enabled: row.canDelete,
                child: const _ActionTile(
                  icon: Icons.delete_outline_rounded,
                  label: 'Delete',
                ),
              ),
            if (permissions.canClearActuals)
              PopupMenuItem<ActivityRegisterAction>(
                value: ActivityRegisterAction.clearActuals,
                enabled: row.canClearActuals,
                child: const _ActionTile(
                  icon: Icons.sync_rounded,
                  label: 'Clear Actuals',
                ),
              ),
          ];
        },
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 18),
        const SizedBox(width: 10),
        Text(label),
      ],
    );
  }
}
