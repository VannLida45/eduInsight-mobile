import 'package:edu_insight/core/push/push_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('without Firebase config, push is disabled and calls are no-ops',
      () async {
    final push = PushService.instance;
    await push.init();
    expect(push.isAvailable, isFalse);
    await push.registerDevice();
    await push.unregisterDevice();
    expect(push.consumePendingOpenAlerts(), isFalse);
  });

  test('platform name matches the backend enum', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(PushService.platformName, 'IOS');
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(PushService.platformName, 'ANDROID');
    debugDefaultTargetPlatformOverride = null;
  });
}
