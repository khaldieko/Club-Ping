import 'package:club_ping/main.dart';
import 'package:club_ping/screens/login_screen.dart';
import 'package:club_ping/screens/signup_flow.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps a frame far enough for entrance fades without waiting on the
/// repeating club-background animation (pumpAndSettle would never finish).
Future<void> _show(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(430, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 800));
}

void main() {
  testWidgets('splash offers account creation and login', (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ClubPingApp());
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Already a member? Log in'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().contains('Terms & Privacy'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('login shows email and marks phone as unavailable', (tester) async {
    await _show(tester, const LoginScreen());

    expect(find.text('Welcome\nback'), findsOneWidget);
    expect(find.text('Continue with Email'), findsOneWidget);
    expect(find.text('Continue with Phone'), findsOneWidget);
    expect(find.text('Coming soon'), findsOneWidget);
    // Apple Sign In is iOS-only. This VM is not iOS.
    expect(find.text('Continue with Apple'), findsNothing);
  });

  testWidgets('signup email step validates before any account is created',
      (tester) async {
    await _show(tester, const SignupFlow());

    await tester.tap(find.text('Email & Password'));
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Enter your email.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'not-an-email');
    await tester.enterText(find.byType(TextField).at(1), 'secret1');
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'ada@example.com');
    await tester.enterText(find.byType(TextField).at(1), '123');
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Password must be at least 6 characters.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), 'secret1');
    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Tell us\nabout you'), findsOneWidget);
  });

  testWidgets('signup blocks under-18 and requires a photo', (tester) async {
    await _show(tester, const SignupFlow(skipToProfile: true));

    expect(find.text('Tell us\nabout you'), findsOneWidget);
    expect(find.text('Must be 18+'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Please enter your first name.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Ada');
    await tester.enterText(find.byType(TextField).at(1), '17');
    await tester.tap(find.text('Woman'));
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('You must be 18 or older to join.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), '24');
    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Add your\nphoto'), findsOneWidget);

    await tester.tap(find.text('Add Photo'));
    await tester.pump();
    expect(
      find.text('Please add a profile photo to continue.'),
      findsOneWidget,
    );
  });
}
