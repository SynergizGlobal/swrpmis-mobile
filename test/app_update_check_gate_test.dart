import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/core/app_update/app_update_check_gate.dart';

void main() {
  test('QA release build skips update check', () {
    expect(
      shouldCheckForAppUpdate(isQa: true, isReleaseMode: true),
      isFalse,
    );
  });

  test('QA debug build skips update check', () {
    expect(
      shouldCheckForAppUpdate(isQa: true, isReleaseMode: false),
      isFalse,
    );
  });

  test('prod debug build skips update check', () {
    expect(
      shouldCheckForAppUpdate(isQa: false, isReleaseMode: false),
      isFalse,
    );
  });

  test('prod release build runs update check', () {
    expect(
      shouldCheckForAppUpdate(isQa: false, isReleaseMode: true),
      isTrue,
    );
  });
}