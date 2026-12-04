import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/core/notifications/notification_route_resolver.dart';
import 'package:swr_pmis_mobile/src/features/issues/presentation/pages/add_issue_form_page.dart';
import 'package:swr_pmis_mobile/src/features/issues/presentation/pages/issues_page.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_user_role.dart';

void main() {
  test(
    'issue notifications resolve to the issue form route with notify flag',
    () {
      for (final String type in const <String>[
        'ISSUE_TO_BE_VERIFIED',
        'ISSUE_APPROVED',
        'ISSUE_REJECTED',
      ]) {
        expect(
          NotificationRouteResolver.resolve(
            type: type,
            role: RfiUserRole.unknown,
            referenceType: 'ISSUE',
            referenceId: 'ISS_42',
          ),
          '/module/issues/add?issueId=ISS_42&notify=1',
        );
      }

      expect(
        NotificationRouteResolver.resolve(
          type: 'CUSTOM_ISSUE_EVENT',
          role: RfiUserRole.unknown,
          referenceType: 'ISSUE',
          referenceId: 'ISS_99',
        ),
        '/module/issues/add?issueId=ISS_99&notify=1',
      );
    },
  );

  test('issue notifications without id fall back to Issues list', () {
    expect(
      NotificationRouteResolver.resolve(
        type: 'ISSUE_TO_BE_VERIFIED',
        role: RfiUserRole.unknown,
        referenceType: 'ISSUE',
        referenceId: '',
      ),
      IssuesPage.routePath,
    );
    expect(
      NotificationRouteResolver.resolve(
        type: null,
        role: RfiUserRole.unknown,
        referenceType: 'ISSUE',
        referenceId: null,
      ),
      IssuesPage.routePath,
    );
  });

  test('referenceIdFromData extracts issue_id and issueId', () {
    expect(
      NotificationRouteResolver.referenceIdFromData(<String, dynamic>{
        'issue_id': 'ISS_101',
      }),
      'ISS_101',
    );
    expect(
      NotificationRouteResolver.referenceIdFromData(<String, dynamic>{
        'issueId': 'ISS_102',
      }),
      'ISS_102',
    );
    expect(
      AddIssueFormPage.location(issueId: 'ISS_102', fromNotification: true),
      '/module/issues/add?issueId=ISS_102&notify=1',
    );
    expect(AddIssueFormPage.location(), AddIssueFormPage.routePath);
  });
}
