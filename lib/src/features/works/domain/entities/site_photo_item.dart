import 'package:intl/intl.dart';
import 'package:swr_pmis_mobile/src/features/works/domain/entities/site_photo_row.dart';

/// One gallery photo after flattening a [SitePhotoRow] `photos` array,
/// matching the web Structure Gallery card model.
class SitePhotoItem {
  const SitePhotoItem({
    required this.id,
    required this.fileName,
    required this.type,
    required this.structure,
    required this.section,
    required this.component,
    required this.element,
    required this.activity,
    required this.description,
    required this.day,
  });

  final String id;
  final String fileName;
  final String type;
  final String structure;
  final String section;
  final String component;
  final String element;
  final String activity;
  final String description;
  final DateTime? day;

  String get dayKey {
    final DateTime? value = day;
    if (value == null) {
      return '';
    }
    return DateFormat('yyyy-MM-dd').format(value);
  }

  String get componentKey => '$component||$element';

  String get componentLabel =>
      element.isEmpty ? component : '$component – $element';

  String get dateLabel => sitePhotoDateLabel(day);

  String get dateWeekLabel {
    final DateTime? value = day;
    if (value == null) {
      return '—';
    }
    return '${sitePhotoDateLabel(value)} (Week ${sitePhotoIsoWeek(value)})';
  }

  String get caption {
    if (activity.isNotEmpty) {
      return activity;
    }
    if (description.isNotEmpty) {
      return description;
    }
    return '';
  }

  static List<SitePhotoItem> flatten(List<SitePhotoRow> rows) {
    final List<SitePhotoItem> items = <SitePhotoItem>[];
    for (int rowIndex = 0; rowIndex < rows.length; rowIndex++) {
      final SitePhotoRow row = rows[rowIndex];
      for (int photoIndex = 0; photoIndex < row.photos.length; photoIndex++) {
        final String fileName = row.photos[photoIndex].trim();
        if (fileName.isEmpty) {
          continue;
        }
        items.add(
          SitePhotoItem(
            id: '$rowIndex-$photoIndex',
            fileName: fileName,
            type: row.galleryType,
            structure: row.galleryStructure,
            section: row.gallerySection,
            component: row.galleryComponent,
            element: row.galleryElement,
            activity: row.galleryActivity,
            description: row.galleryDescription,
            day: row.createdAt == null
                ? null
                : DateTime(
                    row.createdAt!.year,
                    row.createdAt!.month,
                    row.createdAt!.day,
                  ),
          ),
        );
      }
    }
    return items;
  }
}

const List<String> _months = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Web `Kve`: `22-Dec-2026`.
String sitePhotoDateLabel(DateTime? day) {
  if (day == null) {
    return '—';
  }
  final String dd = day.day.toString().padLeft(2, '0');
  return '$dd-${_months[day.month - 1]}-${day.year}';
}

/// Web ISO week (`Yve`).
int sitePhotoIsoWeek(DateTime day) {
  final DateTime utc = DateTime.utc(day.year, day.month, day.day);
  final DateTime thursday = utc.add(Duration(days: 4 - utc.weekday));
  final DateTime jan1 = DateTime.utc(thursday.year, 1, 1);
  return ((thursday.difference(jan1).inDays + 1) / 7).ceil();
}
