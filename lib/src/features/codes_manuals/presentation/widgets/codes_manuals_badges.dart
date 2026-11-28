import 'package:flutter/material.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';

class CodesManualsDisciplineBadge extends StatelessWidget {
  const CodesManualsDisciplineBadge({super.key, required this.discipline});

  final String discipline;

  @override
  Widget build(BuildContext context) {
    final _BadgeColors colors = _disciplineColors(
      discipline,
      Theme.of(context).brightness == Brightness.dark,
    );
    return _BadgeChip(label: discipline, colors: colors);
  }
}

class CodesManualsDocumentTypeBadge extends StatelessWidget {
  const CodesManualsDocumentTypeBadge({super.key, required this.documentType});

  final String documentType;

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final _BadgeColors colors = _BadgeColors(
      background: dark
          ? scheme.primary.withValues(alpha: 0.22)
          : const Color(0xFFDCE9F8),
      foreground: dark ? scheme.primary : const Color(0xFF1E4F8A),
    );
    return _BadgeChip(label: documentType, colors: colors);
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({required this.label, required this.colors});

  final String label;
  final _BadgeColors colors;

  @override
  Widget build(BuildContext context) {
    final String text = label.trim().isEmpty ? '—' : label.trim();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: colors.foreground,
          fontWeight: FontWeight.w700,
          height: 1.2,
        ),
      ),
    );
  }
}

class _BadgeColors {
  const _BadgeColors({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}

_BadgeColors _disciplineColors(String discipline, bool dark) {
  switch (discipline.trim().toLowerCase()) {
    case 'civil':
      return _BadgeColors(
        background: dark
            ? const Color(0xFF5C3A1E).withValues(alpha: 0.55)
            : const Color(0xFFF8E4D4),
        foreground: dark ? const Color(0xFFFFC998) : const Color(0xFF9A4E12),
      );
    case 'electrical':
      return _BadgeColors(
        background: dark
            ? const Color(0xFF5C4A12).withValues(alpha: 0.55)
            : const Color(0xFFFFF3CD),
        foreground: dark ? const Color(0xFFFFE08A) : const Color(0xFF9A6B00),
      );
    case 'ohe':
      return _BadgeColors(
        background: dark
            ? AppTheme.brandPrimary.withValues(alpha: 0.35)
            : const Color(0xFFD6E8FB),
        foreground: dark ? const Color(0xFF9DC0F0) : const Color(0xFF1E4F8A),
      );
    case 'track':
      return _BadgeColors(
        background: dark
            ? const Color(0xFF1F4D3A).withValues(alpha: 0.55)
            : const Color(0xFFD8F3E7),
        foreground: dark ? const Color(0xFF8FE0BF) : const Color(0xFF0F6B4C),
      );
    case 'signalling':
    case 'signaling':
      return _BadgeColors(
        background: dark
            ? const Color(0xFF3A2A55).withValues(alpha: 0.55)
            : const Color(0xFFE8DFF8),
        foreground: dark ? const Color(0xFFD0B8FF) : const Color(0xFF5B3A9A),
      );
    case 'telecom':
      return _BadgeColors(
        background: dark
            ? const Color(0xFF1E3F55).withValues(alpha: 0.55)
            : const Color(0xFFD9F0F7),
        foreground: dark ? const Color(0xFF9AD7EC) : const Color(0xFF0F5F75),
      );
    default:
      return _BadgeColors(
        background: dark
            ? Colors.white.withValues(alpha: 0.08)
            : const Color(0xFFE8EEF5),
        foreground: dark ? const Color(0xFFB7C7DC) : const Color(0xFF475569),
      );
  }
}
