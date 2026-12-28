import 'package:swr_pmis_mobile/src/features/works/domain/entities/site_photo_item.dart';

class SitePhotoStructureNode {
  const SitePhotoStructureNode({required this.name, required this.count});

  final String name;
  final int count;
}

class SitePhotoTypeNode {
  const SitePhotoTypeNode({
    required this.type,
    required this.total,
    required this.structures,
  });

  final String type;
  final int total;
  final List<SitePhotoStructureNode> structures;
}

class SitePhotoSelection {
  const SitePhotoSelection({required this.type, required this.structure});

  final String type;
  final String structure;

  @override
  bool operator ==(Object other) {
    return other is SitePhotoSelection &&
        other.type == type &&
        other.structure == structure;
  }

  @override
  int get hashCode => Object.hash(type, structure);
}

class SitePhotoComponentOption {
  const SitePhotoComponentOption({
    required this.key,
    required this.component,
    required this.label,
    required this.count,
    required this.dateCount,
  });

  final String key;
  final String component;
  final String label;
  final int count;
  final int dateCount;
}

class SitePhotoDateGroup {
  const SitePhotoDateGroup({
    required this.dayKey,
    required this.day,
    required this.photos,
  });

  final String dayKey;
  final DateTime day;
  final List<SitePhotoItem> photos;
}

class SitePhotosGallery {
  SitePhotosGallery._();

  static const String allChip = 'All';

  static int naturalCompare(String a, String b) {
    final RegExp tokens = RegExp(r'(\d+|\D+)');
    final List<String> left = tokens
        .allMatches(a.toLowerCase())
        .map((Match m) => m.group(0)!)
        .toList();
    final List<String> right = tokens
        .allMatches(b.toLowerCase())
        .map((Match m) => m.group(0)!)
        .toList();
    final int n = left.length < right.length ? left.length : right.length;
    for (int i = 0; i < n; i++) {
      final int? ln = int.tryParse(left[i]);
      final int? rn = int.tryParse(right[i]);
      final int cmp = (ln != null && rn != null)
          ? ln.compareTo(rn)
          : left[i].compareTo(right[i]);
      if (cmp != 0) {
        return cmp;
      }
    }
    return left.length.compareTo(right.length);
  }

  static List<SitePhotoTypeNode> tree(
    List<SitePhotoItem> items, {
    String search = '',
  }) {
    final String query = search.trim().toLowerCase();
    final Map<String, Map<String, int>> grouped = <String, Map<String, int>>{};
    for (final SitePhotoItem item in items) {
      if (query.isNotEmpty &&
          !item.structure.toLowerCase().contains(query) &&
          !item.type.toLowerCase().contains(query)) {
        continue;
      }
      grouped.putIfAbsent(item.type, () => <String, int>{});
      grouped[item.type]![item.structure] =
          (grouped[item.type]![item.structure] ?? 0) + 1;
    }
    final List<String> types = grouped.keys.toList()..sort(naturalCompare);
    return types.map((String type) {
      final Map<String, int> structures = grouped[type]!;
      final List<String> names = structures.keys.toList()..sort(naturalCompare);
      final List<SitePhotoStructureNode> nodes = names
          .map(
            (String name) =>
                SitePhotoStructureNode(name: name, count: structures[name]!),
          )
          .toList();
      final int total = nodes.fold<int>(
        0,
        (int sum, SitePhotoStructureNode node) => sum + node.count,
      );
      return SitePhotoTypeNode(type: type, total: total, structures: nodes);
    }).toList();
  }

  static SitePhotoSelection? defaultSelection(List<SitePhotoTypeNode> tree) {
    if (tree.isEmpty || tree.first.structures.isEmpty) {
      return null;
    }
    return SitePhotoSelection(
      type: tree.first.type,
      structure: tree.first.structures.first.name,
    );
  }

  static List<SitePhotoItem> forStructure(
    List<SitePhotoItem> items,
    SitePhotoSelection? selection,
  ) {
    if (selection == null) {
      return const <SitePhotoItem>[];
    }
    return items
        .where(
          (SitePhotoItem item) =>
              item.type == selection.type &&
              item.structure == selection.structure,
        )
        .toList();
  }

  static String sectionsLabel(List<SitePhotoItem> items) {
    final Set<String> seen = <String>{};
    final List<String> sections = <String>[];
    for (final SitePhotoItem item in items) {
      if (item.section.isEmpty ||
          item.section == '—' ||
          seen.contains(item.section)) {
        continue;
      }
      seen.add(item.section);
      sections.add(item.section);
    }
    return sections.join(', ');
  }

  static ({String min, String max}) dateBounds(List<SitePhotoItem> items) {
    final List<String> keys =
        items
            .map((SitePhotoItem item) => item.dayKey)
            .where((String key) => key.isNotEmpty)
            .toList()
          ..sort();
    if (keys.isEmpty) {
      return (min: '', max: '');
    }
    return (min: keys.first, max: keys.last);
  }

  static List<SitePhotoItem> inDateRange(
    List<SitePhotoItem> items, {
    DateTime? fromDate,
    DateTime? toDate,
  }) {
    if (fromDate == null && toDate == null) {
      return items;
    }
    final String fromKey = fromDate == null
        ? ''
        : '${fromDate.year.toString().padLeft(4, '0')}-${fromDate.month.toString().padLeft(2, '0')}-${fromDate.day.toString().padLeft(2, '0')}';
    final String toKey = toDate == null
        ? ''
        : '${toDate.year.toString().padLeft(4, '0')}-${toDate.month.toString().padLeft(2, '0')}-${toDate.day.toString().padLeft(2, '0')}';
    return items.where((SitePhotoItem item) {
      if (item.dayKey.isEmpty) {
        return false;
      }
      if (fromKey.isNotEmpty && item.dayKey.compareTo(fromKey) < 0) {
        return false;
      }
      if (toKey.isNotEmpty && item.dayKey.compareTo(toKey) > 0) {
        return false;
      }
      return true;
    }).toList();
  }

  static List<({String component, int count})> componentChips(
    List<SitePhotoItem> items,
  ) {
    final Map<String, int> counts = <String, int>{};
    for (final SitePhotoItem item in items) {
      counts[item.component] = (counts[item.component] ?? 0) + 1;
    }
    final List<String> names = counts.keys.toList()..sort(naturalCompare);
    return names
        .map((String name) => (component: name, count: counts[name]!))
        .toList();
  }

  /// Gallery groups: filter chip, newest date first, then group by component.
  static List<({String component, List<SitePhotoItem> photos})> galleryGroups(
    List<SitePhotoItem> items, {
    required String chip,
  }) {
    final List<SitePhotoItem> filtered =
        items
            .where(
              (SitePhotoItem item) => chip == allChip || item.component == chip,
            )
            .toList()
          ..sort(
            (SitePhotoItem a, SitePhotoItem b) => b.dayKey.compareTo(a.dayKey),
          );
    final Map<String, List<SitePhotoItem>> grouped =
        <String, List<SitePhotoItem>>{};
    for (final SitePhotoItem item in filtered) {
      grouped.putIfAbsent(item.component, () => <SitePhotoItem>[]).add(item);
    }
    final List<String> names = grouped.keys.toList()..sort(naturalCompare);
    return names
        .map((String name) => (component: name, photos: grouped[name]!))
        .toList();
  }

  static List<SitePhotoComponentOption> componentOptions(
    List<SitePhotoItem> structureItems,
  ) {
    final Map<String, SitePhotoComponentOption> options =
        <String, SitePhotoComponentOption>{};
    final Map<String, Set<String>> dates = <String, Set<String>>{};
    for (final SitePhotoItem item in structureItems) {
      final String key = item.componentKey;
      dates.putIfAbsent(key, () => <String>{});
      if (item.dayKey.isNotEmpty) {
        dates[key]!.add(item.dayKey);
      }
      final SitePhotoComponentOption? existing = options[key];
      options[key] = SitePhotoComponentOption(
        key: key,
        component: item.component,
        label: item.componentLabel,
        count: (existing?.count ?? 0) + 1,
        dateCount: dates[key]!.length,
      );
    }
    final List<SitePhotoComponentOption> list = options.values.toList()
      ..sort(
        (SitePhotoComponentOption a, SitePhotoComponentOption b) =>
            naturalCompare(a.label, b.label),
      );
    return list;
  }

  /// Web default: keep current key if still present, else the option with the
  /// most unique dates.
  static String defaultComponentKey(
    List<SitePhotoComponentOption> options, {
    String current = '',
  }) {
    if (options.any(
      (SitePhotoComponentOption option) => option.key == current,
    )) {
      return current;
    }
    if (options.isEmpty) {
      return '';
    }
    final List<SitePhotoComponentOption> ranked =
        List<SitePhotoComponentOption>.from(options)..sort(
          (SitePhotoComponentOption a, SitePhotoComponentOption b) =>
              b.dateCount.compareTo(a.dateCount),
        );
    return ranked.first.key;
  }

  /// Group Compare / Timeline shortcut: element of [component] with most dates.
  static String componentKeyForChip(
    List<SitePhotoComponentOption> options,
    String component,
  ) {
    final List<SitePhotoComponentOption> matches =
        options
            .where(
              (SitePhotoComponentOption option) =>
                  option.component == component,
            )
            .toList()
          ..sort(
            (SitePhotoComponentOption a, SitePhotoComponentOption b) =>
                b.dateCount.compareTo(a.dateCount),
          );
    return matches.isEmpty ? '' : matches.first.key;
  }

  static List<SitePhotoDateGroup> dateGroups(
    List<SitePhotoItem> structureItems,
    String componentKey,
  ) {
    final Map<String, SitePhotoDateGroup> groups =
        <String, SitePhotoDateGroup>{};
    for (final SitePhotoItem item in structureItems) {
      if (item.componentKey != componentKey ||
          item.dayKey.isEmpty ||
          item.day == null) {
        continue;
      }
      final SitePhotoDateGroup? existing = groups[item.dayKey];
      if (existing == null) {
        groups[item.dayKey] = SitePhotoDateGroup(
          dayKey: item.dayKey,
          day: item.day!,
          photos: <SitePhotoItem>[item],
        );
      } else {
        existing.photos.add(item);
      }
    }
    final List<SitePhotoDateGroup> list = groups.values.toList()
      ..sort(
        (SitePhotoDateGroup a, SitePhotoDateGroup b) =>
            a.dayKey.compareTo(b.dayKey),
      );
    return list;
  }

  /// Default compare window: second-last date vs last date.
  static ({String left, String right}) defaultComparePeriod(
    List<SitePhotoDateGroup> dates,
  ) {
    if (dates.isEmpty) {
      return (left: '', right: '');
    }
    return (
      left: dates[dates.length >= 2 ? dates.length - 2 : 0].dayKey,
      right: dates.last.dayKey,
    );
  }

  static bool canShiftCompare({
    required List<SitePhotoDateGroup> dates,
    required String leftKey,
    required String rightKey,
    required int delta,
  }) {
    final int left = dates.indexWhere(
      (SitePhotoDateGroup group) => group.dayKey == leftKey,
    );
    final int right = dates.indexWhere(
      (SitePhotoDateGroup group) => group.dayKey == rightKey,
    );
    if (left < 0 || right < 0) {
      return false;
    }
    final int minIndex = left < right ? left : right;
    final int maxIndex = left > right ? left : right;
    return minIndex + delta >= 0 && maxIndex + delta < dates.length;
  }

  static int? gapDays(SitePhotoDateGroup? left, SitePhotoDateGroup? right) {
    if (left == null || right == null) {
      return null;
    }
    return left.day.difference(right.day).inDays.abs();
  }
}
