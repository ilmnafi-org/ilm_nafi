import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_nafi/core/session.dart';
import 'package:ilm_nafi/core/token_store.dart';
import 'package:ilm_nafi/main.dart';


import 'support/fake_api.dart';
import 'support/fixtures.dart';

/// Advances past the 1.5s branded splash and the route transition. Avoids
/// `pumpAndSettle` because the home countdown ticks every second.
Future<void> _launch(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const IlmNafiApp());
  await tester.pump(const Duration(milliseconds: 800));
  await tester.pump(const Duration(milliseconds: 800));
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(FakeApi.install);

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SessionController.instance.resetForTesting();
    FakeApi.reset(defaultFakeHandler());
  });

  testWidgets('a stored session opens straight into the signed-in shell', (tester) async {
    FlutterSecureStorage.setMockInitialValues({
      'ilm_nafi_session_v2': sessionPayload(),
      'ilm_nafi_profile_cache_v1': profilePayload(),
    });

    await _launch(tester);

    expect(find.text('Assalamu alaikum, Amina'), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
    expect(SessionController.instance.isSignedIn, isTrue);
    expect(FakeApi.requests.any((request) => request.path == '/auth/me'), isTrue);
    expect(find.text('Prayer times unavailable'), findsNothing);
    expect(find.text('Asr'), findsWidgets);

    // The background refresh updates the cached profile from the network.
    final settings = SessionController.instance.settings;
    expect(settings.timezone, 'Africa/Lagos');
    expect(settings.hasPrayerLocation, isTrue);
  });

  testWidgets('a cached session still opens offline with saved settings', (tester) async {
    FlutterSecureStorage.setMockInitialValues({
      'ilm_nafi_session_v2': sessionPayload(),
      'ilm_nafi_profile_cache_v1': profilePayload(),
    });
    FakeApi.reset(defaultFakeHandler(offline: true));

    await _launch(tester);

    expect(find.text('Assalamu alaikum, Amina'), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
    expect(SessionController.instance.isSignedIn, isTrue);
    expect(SessionController.instance.settings.timezone, 'Africa/Lagos');
    expect(SessionController.instance.settings.hasPrayerLocation, isTrue);
  });

  testWidgets('a rejected refresh token clears the stored session and returns to sign in', (tester) async {
    FlutterSecureStorage.setMockInitialValues({
      'ilm_nafi_session_v2': sessionPayload(),
      'ilm_nafi_profile_cache_v1': profilePayload(),
    });
    FakeApi.reset((request) {
      if (request.path == '/auth/me' || request.path == '/auth/refresh') {
        throw FakeApiError(401, 'UNAUTHORIZED', 'Session expired');
      }
      return defaultFakeHandler()(request);
    });

    await _launch(tester);
    // Let the background refresh finish and drive the gate back to auth.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Welcome back'), findsOneWidget);
    expect(SessionController.instance.isSignedIn, isFalse);

    final fresh = TokenStore();
    expect(await fresh.read(), isNull);
    expect(await fresh.readProfile(), isNull);
  });

  testWidgets('signing out clears tokens and cached profile', (tester) async {
    FlutterSecureStorage.setMockInitialValues({
      'ilm_nafi_session_v2': sessionPayload(),
      'ilm_nafi_profile_cache_v1': profilePayload(),
    });
    await _launch(tester);
    expect(SessionController.instance.isSignedIn, isTrue);

    await SessionController.instance.signOut();
    await tester.pump(const Duration(milliseconds: 500));

    expect(SessionController.instance.isSignedIn, isFalse);
    final fresh = TokenStore();
    expect(await fresh.read(), isNull);
    expect(await fresh.readProfile(), isNull);
  });
}
