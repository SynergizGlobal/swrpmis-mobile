import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/core/network/activity_register_api_path.dart';

void main() {
  test('detects activity-register API paths', () {
    expect(
      isActivityRegisterApiPath('/api/activity-register/permissions'),
      isTrue,
    );
    expect(
      isActivityRegisterApiPath('/api/activity-register/activities/12'),
      isTrue,
    );
    expect(isActivityRegisterApiPath('/api/issues/list'), isFalse);
    expect(isActivityRegisterApiPath('/login'), isFalse);
  });
}
