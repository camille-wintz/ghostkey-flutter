import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/app_update/rule.dart';

void main() {
  test('below the minimum, an update is required whatever the store says', () {
    expect(updateCall(build: 32, minimum: 33), UpdateCall.required);
    expect(updateCall(build: 32, minimum: 33, downloaded: true), UpdateCall.required);
  });

  test('at or above the minimum, or with none, nothing is required', () {
    expect(updateCall(build: 33, minimum: 33), UpdateCall.none);
    expect(updateCall(build: 32), UpdateCall.none);
  });

  test('a download already made installs', () {
    expect(updateCall(build: 32, downloaded: true, storeHasUpdate: true), UpdateCall.install);
  });

  test('a newer build is offered only once Play has had its days', () {
    expect(updateCall(build: 32, storeHasUpdate: true, staleDays: 1), UpdateCall.none);
    expect(updateCall(build: 32, storeHasUpdate: true), UpdateCall.none);
    expect(updateCall(build: 32, storeHasUpdate: true, staleDays: offerAfterDays), UpdateCall.offer);
  });
}
