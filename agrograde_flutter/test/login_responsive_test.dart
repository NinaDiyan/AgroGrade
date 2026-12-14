import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrograde/features/auth/login_screen.dart';

void main() {
  group('LoginScreen Responsive Layout Tests', () {
    testWidgets('Renders properly on iPhone / smartphone screen (390 x 844)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('AgroGrade'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);

      // Verify input fields are rendered within phone boundaries
      final emailFieldFinder = find.widgetWithText(TextField, 'Enter Email or Username');
      expect(emailFieldFinder, findsOneWidget);
      final emailSize = tester.getSize(emailFieldFinder);
      expect(emailSize.width, lessThanOrEqualTo(390));
      expect(emailSize.width, greaterThan(250));
    });

    testWidgets('Renders properly and centered on Tablet screen (768 x 1024)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(768 * 2, 1024 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('AgroGrade'), findsOneWidget);

      // Verify form is bounded by maxWidth (420)
      final emailFieldFinder = find.widgetWithText(TextField, 'Enter Email or Username');
      expect(emailFieldFinder, findsOneWidget);
      final emailSize = tester.getSize(emailFieldFinder);
      expect(emailSize.width, lessThanOrEqualTo(420));
    });

    testWidgets('Renders properly with constrained width on Desktop screen (1440 x 900)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('AgroGrade'), findsOneWidget);

      // Verify form is bounded by maxWidth (420) and not stretching across 1440px
      final emailFieldFinder = find.widgetWithText(TextField, 'Enter Email or Username');
      expect(emailFieldFinder, findsOneWidget);
      final emailSize = tester.getSize(emailFieldFinder);
      expect(emailSize.width, lessThanOrEqualTo(420));
      expect(emailSize.width, greaterThan(300));

      final signInButtonFinder = find.text('Sign In');
      final buttonSize = tester.getSize(signInButtonFinder);
      expect(buttonSize.width, lessThanOrEqualTo(420));
    });
  });
}
