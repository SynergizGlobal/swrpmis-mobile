import 'package:flutter/material.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_filter_option.dart';

/// Multi-select field styled like [RfiFilterField] with chip summary and a
/// checkbox modal selector (reusing the RFI multi-select dialog pattern).
class IssueMultiSelectField extends StatelessWidget {
  const IssueMultiSelectField({
    super.key,
    required this.label,
    required this.options,
    required this.selectedIds,
    required this.onChanged,
    this.enabled = true,
    this.emptyLabel = 'Select',
  });

  final String label;
  final List<RfiFilterOption> options;
  final List<String> selectedIds;
  final ValueChanged<List<String>> onChanged;
  final bool enabled;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final BorderRadius radius = BorderRadius.circular(AppTheme.cardRadius);
    final List<RfiFilterOption> selectedOptions = _resolveSelected();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: IgnorePointer(
        ignoring: !enabled,
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: Material(
            color: palette.fieldFill,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(color: colors.outlineVariant),
            ),
            child: InkWell(
              borderRadius: radius,
              onTap: () => _openSelector(context),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: palette.mutedText,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                  height: 1.2,
                                  letterSpacing: 0.2,
                                ),
                          ),
                          const SizedBox(height: 4),
                          if (selectedOptions.isEmpty)
                            Text(
                              emptyLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: palette.mutedText,
                                  ),
                            )
                          else
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: <Widget>[
                                for (final RfiFilterOption item
                                    in selectedOptions)
                                  Chip(
                                    label: Text(
                                      item.label,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    deleteIcon: const Icon(
                                      Icons.close_rounded,
                                      size: 14,
                                    ),
                                    onDeleted: !enabled
                                        ? null
                                        : () {
                                            final List<String> next =
                                                List<String>.from(selectedIds)
                                                  ..remove(item.id);
                                            onChanged(next);
                                          },
                                    visualDensity: VisualDensity.compact,
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    if (enabled && selectedIds.isNotEmpty)
                      IconButton(
                        tooltip: 'Clear $label',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 32,
                          height: 32,
                        ),
                        onPressed: () => onChanged(const <String>[]),
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: palette.mutedText,
                        ),
                      ),
                    Icon(
                      Icons.arrow_drop_down_rounded,
                      size: 22,
                      color: palette.mutedText,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<RfiFilterOption> _resolveSelected() {
    if (selectedIds.isEmpty) {
      return const <RfiFilterOption>[];
    }
    final Map<String, RfiFilterOption> byId = <String, RfiFilterOption>{
      for (final RfiFilterOption option in options) option.id: option,
    };
    return <RfiFilterOption>[
      for (final String id in selectedIds)
        byId[id] ?? RfiFilterOption(id: id, label: id),
    ];
  }

  Future<void> _openSelector(BuildContext context) async {
    final List<RfiFilterOption> allOptions = <RfiFilterOption>[
      ...options,
      for (final RfiFilterOption extra in _resolveSelected())
        if (!options.any((RfiFilterOption o) => o.id == extra.id)) extra,
    ];
    final List<String>? result = await showDialog<List<String>>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _IssueMultiSelectDialog(
          title: label,
          options: allOptions,
          selectedIds: selectedIds,
        );
      },
    );
    if (result != null) {
      onChanged(result);
    }
  }
}

class _IssueMultiSelectDialog extends StatefulWidget {
  const _IssueMultiSelectDialog({
    required this.title,
    required this.options,
    required this.selectedIds,
  });

  final String title;
  final List<RfiFilterOption> options;
  final List<String> selectedIds;

  @override
  State<_IssueMultiSelectDialog> createState() =>
      _IssueMultiSelectDialogState();
}

class _IssueMultiSelectDialogState extends State<_IssueMultiSelectDialog> {
  late final Set<String> _selected = Set<String>.from(widget.selectedIds);
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final String needle = _search.trim().toLowerCase();
    final List<RfiFilterOption> filtered = needle.isEmpty
        ? widget.options
        : widget.options
              .where(
                (RfiFilterOption o) => o.label.toLowerCase().contains(needle),
              )
              .toList(growable: false);

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: double.maxFinite,
        child: widget.options.isEmpty
            ? const Text('No options available.')
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (widget.options.length > 6) ...<Widget>[
                    TextField(
                      decoration: const InputDecoration(
                        hintText: 'Filter options',
                        prefixIcon: Icon(Icons.search_rounded, size: 18),
                        isDense: true,
                      ),
                      onChanged: (String value) {
                        setState(() => _search = value);
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                  Flexible(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 340),
                      child: filtered.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('No matching options.'),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: filtered.length,
                              itemBuilder: (BuildContext context, int index) {
                                final RfiFilterOption option = filtered[index];
                                final bool checked = _selected.contains(
                                  option.id,
                                );
                                return CheckboxListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
                                  value: checked,
                                  title: Text(option.label),
                                  onChanged: (bool? value) {
                                    setState(() {
                                      if (value == true) {
                                        _selected.add(option.id);
                                      } else {
                                        _selected.remove(option.id);
                                      }
                                    });
                                  },
                                );
                              },
                            ),
                    ),
                  ),
                ],
              ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final List<String> ordered = <String>[
              for (final RfiFilterOption option in widget.options)
                if (_selected.contains(option.id)) option.id,
            ];
            Navigator.of(context).pop(ordered);
          },
          child: const Text('OK'),
        ),
      ],
    );
  }
}
