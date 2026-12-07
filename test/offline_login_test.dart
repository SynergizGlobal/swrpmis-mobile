import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_modules.dart';

void main() {
  test('offline sign-in allows only the remembered user who has a snapshot', () {
    expect(
      offlineLoginDenial(
        hasSnapshot: false,
        typedUserId: 'A',
        typedPassword: 'secret',
        storedUserId: 'A',
        storedPassword: 'secret',
      ),
      isNotNull,
    );
    expect(
      offlineLoginDenial(
        hasSnapshot: true,
        typedUserId: 'B',
        typedPassword: 'secret',
        storedUserId: 'A',
        storedPassword: 'secret',
      ),
      isNotNull,
    );
    expect(
      offlineLoginDenial(
        hasSnapshot: true,
        typedUserId: 'A',
        typedPassword: 'nope',
        storedUserId: 'A',
        storedPassword: 'secret',
      ),
      isNotNull,
    );
    expect(
      offlineLoginDenial(
        hasSnapshot: true,
        typedUserId: 'A',
        typedPassword: 'secret',
        storedUserId: null,
        storedPassword: null,
      ),
      isNotNull,
    );
    expect(
      offlineLoginDenial(
        hasSnapshot: true,
        typedUserId: 'A',
        typedPassword: 'secret',
        storedUserId: 'A',
        storedPassword: 'secret',
      ),
      isNull,
    );
  });
}
