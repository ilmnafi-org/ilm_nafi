import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

/// Walks Learn → Hadith → collection → book and exercises the server-side
/// pagination on the narrations list.
Future<void> _openBook(WidgetTester tester) async {
  await launchApp(tester, size: const Size(360, 740));
  await openTab(tester, 'Learn');

  await tester.tap(find.text('Hadith'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));

  expect(find.text('Sahih al-Bukhari'), findsWidgets);
  await tester.tap(find.text('Sahih al-Bukhari').first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));

  expect(find.text('Revelation'), findsWidgets);
  await tester.tap(find.text('Revelation').first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(FakeApi.install);

  setUp(() {
    seedSignedInSession();
    resetSignedInHarness();
  });

  testWidgets('narration list paginates through the API pages', (tester) async {
    await _openBook(tester);

    // 25 narrations at 10 per page.
    expect(find.text('Page 1 of 3'), findsOneWidget);
    expect(find.text('1–10 of 25'), findsOneWidget);
    expect(find.text('Sahih al-Bukhari 1'), findsWidgets);
    expect(find.text('Sahih al-Bukhari 11'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Next page'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Page 2 of 3'), findsOneWidget);
    expect(find.text('11–20 of 25'), findsOneWidget);
    expect(find.text('Sahih al-Bukhari 11'), findsWidgets);
    expect(find.text('Sahih al-Bukhari 1'), findsNothing);
    expect(
      FakeApi.requests.any((request) => request.path.endsWith('/hadiths') && request.query['page'] == '2'),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('page picker jumps to a chosen page', (tester) async {
    await _openBook(tester);

    await tester.tap(find.text('Page 1 of 3'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.widgetWithText(ChoiceChip, '3'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Page 3 of 3'), findsOneWidget);
    expect(find.text('21–25 of 25'), findsOneWidget);
    expect(find.text('Sahih al-Bukhari 21'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('narration list fits a 320dp phone', (tester) async {
    await launchApp(tester, size: const Size(320, 700));
    await openTab(tester, 'Learn');

    await tester.tap(find.text('Hadith'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Sahih al-Bukhari').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Revelation').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Page 1 of 3'), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.chevron_right), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
