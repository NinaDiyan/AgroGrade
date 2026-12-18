import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:agrograde/core/router/app_router.dart';
import 'package:agrograde/core/theme/app_theme.dart';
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

    testWidgets('Removes Request access and preserves input across Staff/Admin tabs',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Request access must be removed
      expect(find.textContaining('Request access'), findsNothing);
      expect(find.textContaining('New inspector?'), findsNothing);

      // Type credentials on Staff tab, switch to Admin tab, verify text stays
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter Email or Username'),
        'user@agrograde.io',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter Password'),
        'secret123',
      );
      await tester.tap(find.text('Admin'));
      await tester.pumpAndSettle();

      expect(find.text('user@agrograde.io'), findsOneWidget);
      expect(find.text('secret123'), findsOneWidget);
      expect(find.textContaining('Contact IT'), findsOneWidget);
    });

    testWidgets('Forgot password dialog validates and sends reset link in sandbox mode',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();

      expect(find.text('Reset Password'), findsOneWidget);
      expect(find.text('Send Reset Link'), findsOneWidget);

      // Empty submit should show validation error
      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();
      expect(find.text('Username or Email is required'), findsOneWidget);

      // Enter email inside dialog and submit
      final dialogEmailField = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(dialogEmailField, 'staff@agrograde.io');
      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();

      expect(find.text('Reset Link Sent'), findsOneWidget);
      expect(find.text('staff@agrograde.io'), findsOneWidget);
      expect(find.textContaining('Spam / Junk'), findsOneWidget);
      expect(find.byKey(const ValueKey('forgot_contact_it_button')), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.textContaining('Password reset link sent to staff@agrograde.io'),
        findsOneWidget,
      );
    });

    testWidgets('Admin tab Contact IT builds WhatsApp URL for 0172834833 and is clickable',
        (WidgetTester tester) async {
      final msUri = LoginScreen.buildItWhatsAppUri(isMalay: true, accountHint: 'nina');
      expect(msUri.scheme, 'https');
      expect(msUri.host, 'wa.me');
      expect(msUri.path, '/60172834833');
      expect(msUri.queryParameters['text'], contains('nina'));

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Admin'));
      await tester.pumpAndSettle();

      final contactBtn = find.byKey(const ValueKey('contact_it_button'));
      expect(contactBtn, findsOneWidget);
      await tester.ensureVisible(contactBtn);
      await tester.tap(contactBtn);
      await tester.pumpAndSettle();
    });

    testWidgets('Sign In validates empty fields and navigates on valid Staff sandbox login',
        (WidgetTester tester) async {
      final router = GoRouter(
        initialLocation: AppRoutes.login,
        routes: [
          GoRoute(
            path: AppRoutes.login,
            builder: (_, _) => const LoginScreen(),
          ),
          GoRoute(
            path: AppRoutes.staffHome,
            builder: (_, _) => const Scaffold(body: Text('STAFF_HOME')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();
      expect(find.text('Username or Email is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Enter Email or Username'),
        'inspector@agrograde.io',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter Password'),
        'password123',
      );
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();
      expect(find.text('STAFF_HOME'), findsOneWidget);
    });

    testWidgets('Sign In navigates on valid Admin sandbox login',
        (WidgetTester tester) async {
      final router = GoRouter(
        initialLocation: AppRoutes.login,
        routes: [
          GoRoute(
            path: AppRoutes.login,
            builder: (_, _) => const LoginScreen(),
          ),
          GoRoute(
            path: AppRoutes.adminOverview,
            builder: (_, _) => const Scaffold(body: Text('ADMIN_OVERVIEW')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Admin'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Enter Email or Username'),
        'admin@agrograde.io',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter Password'),
        'password123',
      );
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();
      expect(find.text('ADMIN_OVERVIEW'), findsOneWidget);
    });
  });
}
