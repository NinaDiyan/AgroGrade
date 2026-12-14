import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrograde/main.dart';

void main() {
  testWidgets('AgroGrade app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: AgroGradeApp()));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
