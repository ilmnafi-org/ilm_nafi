import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_api.dart';
import 'support/fixtures.dart';
import 'support/harness.dart';

/// Every screen must fit a 320dp-wide phone (the narrowest device we support)
/// without RenderFlex overflows, and every tab must render real API content.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(FakeApi.install);

  setUp(() {
    seedSignedInSession();
    resetSignedInHarness();
  });

  testWidgets('all five tabs render at 320dp without overflow', (tester) async {
    await launchApp(tester, size: const Size(320, 700));

    expect(find.text('Assalamu alaikum, Amina'), findsOneWidget);
    expect(tester.takeException(), isNull);

    for (final tab in ["Qur'an", 'Practice', 'Learn', 'Profile', 'Home']) {
      await openTab(tester, tab);
      expect(tester.takeException(), isNull, reason: 'tab $tab overflowed');
    }
  });

  testWidgets('khatm page renders the create-plan state at 320dp', (tester) async {
    await launchApp(tester, size: const Size(320, 700));
    await openTab(tester, 'Practice');

    await tester.ensureVisible(find.text("Qur'an khatm"));
    await tester.tap(find.text("Qur'an khatm"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Choose how long you need'), findsOneWidget);
    expect(find.text('Start a 30-day plan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a finished khatm plan renders without overflow at 320dp', (tester) async {
    FakeApi.reset(
      defaultFakeHandler(khatmEmpty: false, khatmFinished: true),
    );
    await launchApp(tester, size: const Size(320, 700));
    await openTab(tester, 'Practice');

    await tester.ensureVisible(find.text("Qur'an khatm"));
    await tester.tap(find.text("Qur'an khatm"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('You are finished'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opportunities list handles long scholarship text at 320dp', (tester) async {
    await launchApp(tester, size: const Size(320, 700));
    await openTab(tester, 'Learn');

    await tester.dragUntilVisible(
      find.text('Scholarships').first,
      find.byType(ListView).first,
      const Offset(0, -120),
    );
    await tester.pump();
    await tester.tap(find.text('Scholarships').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Opportunities'), findsOneWidget);
    expect(find.textContaining('King Abdulaziz University Full Merit Scholarship'), findsWidgets);
    expect(tester.takeException(), isNull);

    // The detail page prints long provider URLs; they must wrap, not overflow.
    await tester.tap(find.textContaining('King Abdulaziz University Full Merit').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Scholarship'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Open the official page'),
      find.byType(ListView).last,
      const Offset(0, -200),
    );
    await tester.pump();
    expect(find.text('Open the official page'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mushaf reader and reciter picker render at 320dp', (tester) async {
    await launchApp(tester, size: const Size(320, 700));
    await openTab(tester, "Qur'an");

    await tester.tap(find.text('Al-Ikhlas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('SURAH 112'), findsOneWidget);
    expect(find.textContaining('قُلْ هُوَ'), findsOneWidget);
    expect(find.textContaining('Say, "He is Allah'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Reciter list comes from the curated everyayah catalogue when the API
    // returns an empty list.
    await tester.tap(find.text('Mishary Rashid Alafasy').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Reciter'), findsWidgets);
    expect(find.text('Abdul Basit Abdul Samad'), findsOneWidget);
    expect(find.textContaining('everyayah.com'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
