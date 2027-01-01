import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/features/works/domain/entities/site_photo_item.dart';
import 'package:swr_pmis_mobile/src/features/works/domain/entities/site_photo_row.dart';
import 'package:swr_pmis_mobile/src/features/works/domain/utils/site_photos_filters.dart';
import 'package:swr_pmis_mobile/src/features/works/domain/utils/site_photos_gallery.dart';

void main() {
  group('ApiConstants site photos', () {
    test('site photos display path and Rfi-Storage siteImages path', () {
      expect(
        ApiConstants.sitePhotosDisplayPath,
        '/execution/site-photos-display',
      );
      expect(
        ApiConstants.structureFilePath('uuid_filename.jpeg'),
        '/Rfi-Storage/uploads/siteImages/uuid_filename.jpeg',
      );
      expect(
        ApiConstants.structureFilePath('a b.jpeg'),
        '/Rfi-Storage/uploads/siteImages/a%20b.jpeg',
      );
      expect(
        ApiConstants.structureFilePath(
          '7e90fdc9-e963-425c-a640-069ce883af9e_WhatsApp_Image_2026-11-28_at_19.40.40.jpeg',
        ),
        '/Rfi-Storage/uploads/siteImages/7e90fdc9-e963-425c-a640-069ce883af9e_WhatsApp_Image_2026-11-28_at_19.40.40.jpeg',
      );
      expect(
        ApiConstants.sitePhotoUrl(
          'https://pmis-swrindianrailways.org/swrpmis/',
          '1af48c6e-e658-46aa-8011-976c6ef6242a_668562cd-b6f7-4dc9-8e34-52eb7354f575.jpg',
        ),
        'https://pmis-swrindianrailways.org/swrpmis/Rfi-Storage/uploads/siteImages/1af48c6e-e658-46aa-8011-976c6ef6242a_668562cd-b6f7-4dc9-8e34-52eb7354f575.jpg',
      );
      expect(
        ApiConstants.structurePhotoFileName(
          'https://host/swrpmis/Rfi-Storage/uploads/siteImages/uuid.jpg?x=1',
        ),
        'uuid.jpg',
      );
      expect(
        ApiConstants.structurePhotoFileName(
          'https://host/swrpmis/STRUCTURE_FILES/uuid.jpg?x=1',
        ),
        'uuid.jpg',
      );
      expect(
        ApiConstants.structureFilePath(
          'Rfi-Storage/uploads/siteImages/nested/uuid.jpg',
        ),
        '/Rfi-Storage/uploads/siteImages/uuid.jpg',
      );
    });
  });

  group('SitePhotoRow.fromMap', () {
    test('parses web payload fields and formats date', () {
      final SitePhotoRow row = SitePhotoRow.fromMap(<String, dynamic>{
        'section': 'L441-K441',
        'created_date': '2026-11-12',
        'structure_type': 'Minor Bridge',
        'structure': 'MNB 44 CH 33346 (RCC BOX)',
        'strip_chart_component': 'Foundation',
        'strip_chart_component_id': 'Open Foundation',
        'photos_count': 1,
        'photos': <String>['uuid_filename.jpeg'],
        'activity_name': 'Excavation, Levelling, PCC',
        'rfi_description': 'Excavation Work for Wing Wall',
      });

      expect(row.section, 'L441-K441');
      expect(row.displayDate, '12-11-2026');
      expect(row.structureType, 'Minor Bridge');
      expect(row.structure, 'MNB 44 CH 33346 (RCC BOX)');
      expect(row.structureComponent, 'Foundation');
      expect(row.componentId, 'Open Foundation');
      expect(row.photosCount, 1);
      expect(row.photos, <String>['uuid_filename.jpeg']);
      expect(row.hasPhotos, isTrue);
      expect(row.location, 'N/A');
      expect(row.displayLocation, 'L441-K441');
      expect(row.activityName, 'Excavation, Levelling, PCC');
      expect(row.description, 'Excavation Work for Wing Wall');
    });

    test('null section becomes N/A and empty photos are safe', () {
      final SitePhotoRow row = SitePhotoRow.fromMap(<String, dynamic>{
        'section': null,
        'created_date': null,
        'structure_type': '',
        'structure': 'CH 55800 to CH 66400',
        'strip_chart_component': 'Earthwork Filling',
        'strip_chart_component_id': 'CH 61000 to CH 62000',
        'photos_count': '0',
        'photos': <dynamic>[],
      });

      expect(row.section, 'N/A');
      expect(row.displayDate, 'N/A');
      expect(row.structureType, 'N/A');
      expect(row.photosCount, 0);
      expect(row.hasPhotos, isFalse);
    });

    test('photos_count falls back to photos length', () {
      final SitePhotoRow row = SitePhotoRow.fromMap(<String, dynamic>{
        'structure': 'A',
        'photos': <String>['a.jpeg', 'b.jpeg'],
      });
      expect(row.photosCount, 2);
    });

    test('parses photos encoded as a JSON-like string', () {
      final SitePhotoRow row = SitePhotoRow.fromMap(<String, dynamic>{
        'structure': 'A',
        'photos': '["one.jpeg", "two.jpeg"]',
      });
      expect(row.photos, <String>['one.jpeg', 'two.jpeg']);
      expect(row.photosCount, 2);
    });
  });

  group('SitePhotosFilters', () {
    final List<SitePhotoRow> rows = <SitePhotoRow>[
      SitePhotoRow.fromMap(<String, dynamic>{
        'section': 'L441-K441',
        'created_date': '2026-11-12',
        'structure_type': 'Minor Bridge',
        'structure': 'MNB 44',
        'strip_chart_component': 'Foundation',
        'strip_chart_component_id': 'Open Foundation',
        'photos_count': 1,
        'photos': <String>['a.jpeg'],
      }),
      SitePhotoRow.fromMap(<String, dynamic>{
        'section': null,
        'created_date': '2026-11-10',
        'structure_type': 'Earthwork',
        'structure': 'CH 34000 to CH 55800',
        'strip_chart_component': 'Earthwork Filling',
        'strip_chart_component_id': 'CH 49000 to CH 50000',
        'photos_count': 1,
        'photos': <String>['b.jpeg'],
      }),
      SitePhotoRow.fromMap(<String, dynamic>{
        'section': 'N/A',
        'created_date': '2026-03-26',
        'structure_type': 'Earthwork',
        'structure': 'CH 34000 to CH 55800',
        'strip_chart_component': 'Earthwork Filling',
        'strip_chart_component_id': 'CH 48000 to CH 49000',
        'photos_count': 1,
        'photos': <String>['c.jpeg'],
      }),
    ];

    test('filters by section including N/A', () {
      final List<SitePhotoRow> filtered = SitePhotosFilters.apply(
        rows,
        const SitePhotosFilterState(section: 'N/A'),
      );
      expect(filtered.length, 2);
      expect(
        filtered.every((SitePhotoRow row) => row.section == 'N/A'),
        isTrue,
      );
    });

    test('filters by structure type and date range', () {
      final List<SitePhotoRow> filtered = SitePhotosFilters.apply(
        rows,
        SitePhotosFilterState(
          structureType: 'Earthwork',
          fromDate: DateTime(2026, 11, 10),
          toDate: DateTime(2026, 11, 11),
        ),
      );
      expect(filtered.length, 1);
      expect(filtered.single.componentId, 'CH 49000 to CH 50000');
    });

    test('cascading options exclude unrelated values', () {
      final SitePhotosFilterState state = const SitePhotosFilterState(
        structureType: 'Minor Bridge',
      );
      expect(SitePhotosFilters.structureOptions(rows, state), <String>[
        'All',
        'MNB 44',
      ]);
      expect(SitePhotosFilters.componentIdOptions(rows, state), <String>[
        'All',
        'Open Foundation',
      ]);
    });

    test('clear state reports no active filters', () {
      expect(SitePhotosFilterState.cleared.hasActiveFilters, isFalse);
      expect(
        const SitePhotosFilterState(section: 'L441-K441').hasActiveFilters,
        isTrue,
      );
    });

    test('availableDateBounds uses earliest and latest photo days', () {
      final ({DateTime? earliest, DateTime? latest}) bounds =
          SitePhotosFilters.availableDateBounds(rows);
      expect(bounds.earliest, DateTime(2026, 3, 26));
      expect(bounds.latest, DateTime(2026, 11, 12));
    });

    test('clampToAvailable keeps null and clamps out-of-range days', () {
      final DateTime earliest = DateTime(2026, 3, 26);
      final DateTime latest = DateTime(2026, 3, 31);
      expect(
        SitePhotosFilters.clampToAvailable(
          null,
          earliest: earliest,
          latest: latest,
        ),
        isNull,
      );
      expect(
        SitePhotosFilters.clampToAvailable(
          DateTime(2026, 3, 1),
          earliest: earliest,
          latest: latest,
        ),
        earliest,
      );
      expect(
        SitePhotosFilters.clampToAvailable(
          DateTime(2026, 4, 5),
          earliest: earliest,
          latest: latest,
        ),
        latest,
      );
      expect(
        SitePhotosFilters.clampToAvailable(
          DateTime(2026, 3, 28),
          earliest: earliest,
          latest: latest,
        ),
        DateTime(2026, 3, 28),
      );
    });
  });

  group('Site Photos gallery', () {
    final List<SitePhotoRow> rows = <SitePhotoRow>[
      SitePhotoRow.fromMap(<String, dynamic>{
        'section': 'Thimmarajanahalli (KM 25.4) - Jogihalli (KM 34)',
        'created_date': '2026-12-22',
        'structure_type': 'Earthwork',
        'structure': 'CH 25400 to CH 34000',
        'strip_chart_component': 'Earthwork Filling',
        'strip_chart_component_id': '26720 to 26840, layer Subgrade Top Layer',
        'activity_name': 'Earthwork',
        'rfi_description': 'FDD & Level Checking of Sub Grade Top Layer',
        'photos_count': 2,
        'photos': <String>['a.jpg', 'b.jpg'],
      }),
      SitePhotoRow.fromMap(<String, dynamic>{
        'section': 'Thimmarajanahalli (KM 25.4) - Jogihalli (KM 34)',
        'created_date': '2026-12-22',
        'structure_type': 'Earthwork',
        'structure': 'CH 25400 to CH 34000',
        'strip_chart_component': null,
        'strip_chart_component_id': '25400.00 to 34000.00',
        'activity_name': '',
        'rfi_description':
            'Collection Soil Sampling of Borrow Area No: 16\t32+600\t\n',
        'photos_count': 2,
        'photos': <String>['c.jpg', 'd.jpg'],
      }),
      SitePhotoRow.fromMap(<String, dynamic>{
        'section': 'Thimmarajanahalli (KM 25.4) - Jogihalli (KM 34)',
        'created_date': '2026-12-07',
        'structure_type': 'Earthwork',
        'structure': 'CH 25400 to CH 34000',
        'strip_chart_component': null,
        'strip_chart_component_id': '25400.00 to 34000.00',
        'rfi_description': 'Soil Sampling for Borrow Area No -16',
        'photos_count': 1,
        'photos': <String>['e.jpg'],
      }),
      SitePhotoRow.fromMap(<String, dynamic>{
        'section': 'Thimmarajanahalli (KM 25.4) - Jogihalli (KM 34)',
        'created_date': '2026-11-21',
        'structure_type': 'Earthwork',
        'structure': 'CH 25400 to CH 34000',
        'strip_chart_component': null,
        'strip_chart_component_id': '25400.00 to 34000.00',
        'rfi_description': 'Soil Sampling of Cutting Section Ch. 27+800(RHS)\n',
        'photos_count': 1,
        'photos': <String>['f.jpg'],
      }),
      SitePhotoRow.fromMap(<String, dynamic>{
        'section': 'Thimmarajanahalli (KM 25.4) - Jogihalli (KM 34)',
        'created_date': '2026-12-27',
        'structure_type': 'Minor Bridge',
        'structure': 'MNB 39 CH 31590 (RCC BOX)',
        'strip_chart_component': 'Haunch & Side Walls',
        'strip_chart_component_id': 'Side Wall 1, Side Wall 2',
        'activity_name': 'Reinforcement',
        'rfi_description':
            'Reinforcement  Checking for Wall 1st Lift (A1&A2) Of MNB RCC Box Type\t31+590\tBr. No.: 39\tBHS\n',
        'photos_count': 1,
        'photos': <String>['g.jpg'],
      }),
      SitePhotoRow.fromMap(<String, dynamic>{
        'section': 'Thimmarajanahalli (KM 25.4) - Jogihalli (KM 34)',
        'created_date': '2026-12-25',
        'structure_type': 'Minor Bridge',
        'structure': 'MNB 39 CH 31590 (RCC BOX)',
        'strip_chart_component': 'Haunch & Side Walls',
        'strip_chart_component_id': 'Side Wall 1, Side Wall 2',
        'activity_name': 'Reinforcement',
        'photos_count': 1,
        'photos': <String>['h.jpg'],
      }),
      SitePhotoRow.fromMap(<String, dynamic>{
        'structure_type': null,
        'structure': null,
        'section': 'N/A',
        'photos_count': 1,
        'photos': <String>['i.jpg'],
      }),
    ];

    test('flattens photos and applies web gallery fallbacks', () {
      final List<SitePhotoItem> items = SitePhotoItem.flatten(rows);
      expect(items.length, 9);
      expect(items.first.component, 'Earthwork Filling');
      expect(items[2].componentLabel, 'General – 25400.00 to 34000.00');
      expect(
        items[2].description,
        'Collection Soil Sampling of Borrow Area No: 16 32+600',
      );
      expect(items.last.type, 'Others');
      expect(items.last.structure, 'Unnamed structure');
      expect(sitePhotoDateLabel(DateTime(2026, 12, 22)), '22-Dec-2026');
      expect(sitePhotoIsoWeek(DateTime(2026, 11, 21)), 47);
      expect(sitePhotoIsoWeek(DateTime(2026, 12, 7)), 50);
      expect(sitePhotoIsoWeek(DateTime(2026, 12, 22)), 52);
    });

    test('builds structure tree with photo counts and default selection', () {
      final List<SitePhotoItem> items = SitePhotoItem.flatten(rows);
      final List<SitePhotoTypeNode> tree = SitePhotosGallery.tree(items);
      expect(tree.map((SitePhotoTypeNode n) => n.type).toList(), <String>[
        'Earthwork',
        'Minor Bridge',
        'Others',
      ]);
      expect(tree.first.total, 6);
      expect(tree.first.structures.single.count, 6);
      expect(
        SitePhotosGallery.defaultSelection(tree),
        const SitePhotoSelection(
          type: 'Earthwork',
          structure: 'CH 25400 to CH 34000',
        ),
      );
      expect(
        SitePhotosGallery.tree(
          items,
          search: 'MNB 39',
        ).single.structures.single.name,
        'MNB 39 CH 31590 (RCC BOX)',
      );
    });

    test('gallery groups newest first and compare defaults to latest pair', () {
      final List<SitePhotoItem> items = SitePhotoItem.flatten(rows);
      final List<SitePhotoItem> earthwork = SitePhotosGallery.forStructure(
        items,
        const SitePhotoSelection(
          type: 'Earthwork',
          structure: 'CH 25400 to CH 34000',
        ),
      );
      final groups = SitePhotosGallery.galleryGroups(
        earthwork,
        chip: SitePhotosGallery.allChip,
      );
      expect(groups.map((g) => g.component).toList(), <String>[
        'Earthwork Filling',
        'General',
      ]);
      expect(groups.last.photos.first.dayKey, '2026-12-22');

      final List<SitePhotoComponentOption> options =
          SitePhotosGallery.componentOptions(earthwork);
      expect(
        SitePhotosGallery.defaultComponentKey(options),
        'General||25400.00 to 34000.00',
      );
      final List<SitePhotoDateGroup> dates = SitePhotosGallery.dateGroups(
        earthwork,
        'General||25400.00 to 34000.00',
      );
      expect(dates.map((SitePhotoDateGroup g) => g.dayKey).toList(), <String>[
        '2026-11-21',
        '2026-12-07',
        '2026-12-22',
      ]);
      expect(dates.last.photos.length, 2);
      expect(SitePhotosGallery.defaultComparePeriod(dates), (
        left: '2026-12-07',
        right: '2026-12-22',
      ));
      expect(
        SitePhotosGallery.canShiftCompare(
          dates: dates,
          leftKey: '2026-12-07',
          rightKey: '2026-12-22',
          delta: -1,
        ),
        isTrue,
      );
      expect(
        SitePhotosGallery.canShiftCompare(
          dates: dates,
          leftKey: '2026-12-07',
          rightKey: '2026-12-22',
          delta: 1,
        ),
        isFalse,
      );
    });
  });
}
