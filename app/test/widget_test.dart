import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:student_early_warning/main.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Empty form shows validation errors instead of calling the server', (tester) async {
    await tester.pumpWidget(const StudentApp());
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.byIcon(Icons.analytics_outlined), 400, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byIcon(Icons.analytics_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Some fields are missing or out of range.'), findsOneWidget);
  });

  testWidgets('Out-of-range age is rejected', (tester) async {
    await tester.pumpWidget(const StudentApp());
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Age (years)'), '30');
    await tester.pumpAndSettle();

    expect(find.text('Must be between 15 and 22'), findsOneWidget);
  });
}
