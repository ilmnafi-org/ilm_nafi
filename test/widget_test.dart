import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_nafi/main.dart';

void main() {
  testWidgets('shows the redesigned Ilm Nafi sign-in experience', (WidgetTester tester) async {
    await tester.pumpWidget(const IlmNafiApp());

    expect(find.text('Ilm Nafi'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('opens the redesigned registration form', (WidgetTester tester) async {
    await tester.pumpWidget(const IlmNafiApp());

    await tester.tap(find.text('New to Ilm Nafi? Create an account'));
    await tester.pumpAndSettle();

    expect(find.text('Begin your journey'), findsOneWidget);
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
  });
}
