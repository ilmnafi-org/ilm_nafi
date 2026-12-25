import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_nafi/core/session.dart';
import 'package:ilm_nafi/main.dart';

import 'fake_api.dart';
import 'fixtures.dart';

/// Pumps the real app and advances past the branded splash and the shell
/// transition. Avoids `pumpAndSettle` because the home countdown ticks every
/// second, so the scheduler never goes quiet.
Future<void> launchApp(
  WidgetTester tester, {
  Size size = const Size(360, 740),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const IlmNafiApp());
  await tester.pump(const Duration(milliseconds: 800));
  await tester.pump(const Duration(milliseconds: 800));
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

/// Seeds secure storage with a stored session + cached profile so the app
/// boots straight into the shell.
void seedSignedInSession() {
  FlutterSecureStorage.setMockInitialValues({
    'ilm_nafi_session_v2': sessionPayload(),
    'ilm_nafi_profile_cache_v1': profilePayload(),
  });
}

/// Resets the session singleton and serves the default fake API.
void resetSignedInHarness() {
  SessionController.instance.resetForTesting();
  FakeApi.reset(defaultFakeHandler());
}

/// Taps a bottom-navigation destination by label and waits for its transition.
Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}
