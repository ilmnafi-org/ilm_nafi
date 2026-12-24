import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_nafi/main.dart';

/// The app requires an account: with no stored session the root gate must land
/// on the real sign-in form, never a guest preview.
Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(520, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const IlmNafiApp());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the Ilm Nafi sign-in screen when signed out', (WidgetTester tester) async {
    await _pumpApp(tester);

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Preview the app without an account'), findsNothing);
  });

  testWidgets('opens the registration form', (WidgetTester tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('New to Ilm Nafi? Create an account'));
    await tester.pumpAndSettle();

    expect(find.text('Begin your journey'), findsOneWidget);
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
  });

  testWidgets('requires accepting terms before creating an account', (WidgetTester tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('New to Ilm Nafi? Create an account'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Full name'), 'Amina Yusuf');
    await tester.enterText(find.widgetWithText(TextFormField, 'Email address'), 'amina@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'TestPass123!');
    await tester.enterText(find.widgetWithText(TextFormField, 'Confirm password'), 'TestPass123!');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Please accept the Terms'), findsOneWidget);
  });

  testWidgets('validates email and short passwords before any request', (WidgetTester tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('New to Ilm Nafi? Create an account'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Full name'), 'Amina Yusuf');
    await tester.enterText(find.widgetWithText(TextFormField, 'Email address'), 'not-an-email');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'short');
    await tester.enterText(find.widgetWithText(TextFormField, 'Confirm password'), 'short');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Use at least 8 characters'), findsOneWidget);
  });
}
