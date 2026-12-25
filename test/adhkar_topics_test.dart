import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_nafi/screens/adhkar_page.dart';
import 'package:ilm_nafi/theme/app_colors.dart';

import 'support/fake_api.dart';
import 'support/fixtures.dart';

/// Renders the adhkar hub on its own at a phone-sized viewport.
Future<void> _pumpTopics(WidgetTester tester, {required Size size}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(useMaterial3: true, scaffoldBackgroundColor: AppColors.cream),
      home: const AdhkarPage(),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(FakeApi.install);

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    FakeApi.reset(defaultFakeHandler());
  });

  for (final size in const [Size(320, 700), Size(360, 740)]) {
    testWidgets('adhkar groups render as illustrated cards at ${size.width.toInt()}dp',
        (tester) async {
      await _pumpTopics(tester, size: size);

      expect(find.text('Topics'), findsOneWidget);
      // Groups come from GET /adhkar/groups, grouped by the API's themes.
      expect(find.text('Morning & Evening'), findsOneWidget);
      expect(find.text('Sleep & Waking'), findsOneWidget);
      expect(find.text('أذكار الصباح والمساء'), findsOneWidget);
      expect(find.text('24 adhkar'), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);

      // The grid must fit without a RenderFlex overflow or paint error.
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('group opens its categories, then the remembrance', (tester) async {
    await _pumpTopics(tester, size: const Size(360, 740));

    await tester.tap(find.text('Morning & Evening').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Group page: description, counts and the categories inside it.
    expect(find.text('Morning and evening remembrances.'), findsOneWidget);
    expect(find.text('Morning Remembrance'), findsOneWidget);
    expect(find.text('Choose a topic'), findsOneWidget);
    expect(find.text('1 topics'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Morning Remembrance'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('أَصْبَحْنَا'), findsOneWidget);
    expect(find.text('Mark recited'), findsWidgets);
    expect(find.textContaining('0 of 2 complete'), findsOneWidget);
    expect(
      FakeApi.requests.any((request) => request.path == '/adhkar/categories/1/adhkar'),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('falls back to flat categories when groups are unavailable', (tester) async {
    FakeApi.reset((request) {
      if (request.path == '/adhkar/groups' || request.path.startsWith('/adhkar/groups/')) {
        throw FakeApiError(404, 'NOT_FOUND', 'No groups');
      }
      return defaultFakeHandler()(request);
    });

    await _pumpTopics(tester, size: const Size(360, 740));

    expect(find.text('Morning Remembrance'), findsOneWidget);
    expect(find.text('Words Of Remembrance For Morning And Evening'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
