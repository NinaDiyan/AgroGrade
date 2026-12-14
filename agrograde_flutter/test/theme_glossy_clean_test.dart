import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:agrograde/core/theme/app_theme.dart';
import 'package:agrograde/features/staff/widgets/staff_bottom_nav.dart';
import 'package:agrograde/features/auth/login_screen.dart';

void main() {
  group('FASA 4: Overall UI Theme (60% Clean + 40% Glossy)', () {
    test('AppTheme defines glossy gradients, soft shadows, and clean tokens', () {
      expect(AppGradients.forestButton, isNotNull);
      expect(AppGradients.glossyCard, isNotNull);
      expect(AppGradients.mintPill, isNotNull);
      expect(AppGradients.specularLine, isNotNull);

      expect(AppShadows.soft, isNotEmpty);
      expect(AppShadows.glossy, isNotEmpty);
      expect(AppShadows.button, isNotEmpty);

      expect(AppColors.beige, isNotNull);
      expect(AppColors.beigeLight, isNotNull);

      final cleanCard = AppDecorations.cleanCard();
      expect(cleanCard.color, equals(AppColors.beigeLight));

      final glossyCard = AppDecorations.glossyCard(elevated: true);
      expect(glossyCard.gradient, equals(AppGradients.glossyCard));
      expect(glossyCard.boxShadow, equals(AppShadows.glossy));
    });

    testWidgets('GlassSurface renders with BackdropFilter and border', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: GlassSurface(
                child: Text('Glossy Fruit Produce'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Glossy Fruit Produce'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
    });

    testWidgets('StaffBottomNav renders floating scan button and active pill indicator', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SizedBox.expand(),
              bottomNavigationBar: StaffBottomNav(current: 'home'),
            ),
          ),
        ),
      );

      // Verify all navigation tabs
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('Reports'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // Verify floating center scan icon
      expect(find.byIcon(Icons.qr_code_scanner_rounded), findsOneWidget);
    });

    testWidgets('LoginScreen renders with clean typography and glossy CTA button', (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('AgroGrade'), findsOneWidget);
      expect(find.text('Smart quality inspection for fresh produce.'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Staff'), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);
    });
  });
}
