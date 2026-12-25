import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_nafi/screens/adhkar_page.dart';
import 'package:ilm_nafi/theme/app_colors.dart';

import 'support/fake_api.dart';
import 'support/fixtures.dart';

/// Renders the adhkar topic screen on its own at a phone-sized viewport.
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
    testWidgets('adhkar topics render as illustrated cards at ${size.width.toInt()}dp',
        (tester) async {
      await _pumpTopics(tester, size: size);

      expect(find.text('Topics'), findsOneWidget);
      // Topic titles come from the API categories, not a hard-coded list.
      expect(find.text('Morning & Evening'), findsOneWidget);
      expect(find.text('After Salah'), findsOneWidget);
      // Each card carries its Arabic name and the category artwork.
      expect(find.text('أذكار الصباح والمساء'), findsOneWidget);
      // Each card draws its own artwork.
      expect(find.byType(CustomPaint), findsWidgets);

      // The grid must fit without a RenderFlex overflow or paint error.
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('tapping a topic card opens that topic', (tester) async {
    await _pumpTopics(tester, size: const Size(360, 740));

    await tester.tap(find.text('Morning & Evening').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Morning & Evening'), findsWidgets);
    expect(find.textContaining('أَصْبَحْنَا'), findsOneWidget);
    expect(find.text('Mark recited'), findsWidgets);
    expect(FakeApi.requests.any((request) => request.path == '/adhkar/categories/1/adhkar'),
        isTrue);
    expect(tester.takeException(), isNull);
  });
}
