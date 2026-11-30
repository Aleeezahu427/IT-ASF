import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remindme/screens/create_child_account_page.dart';

void main() {
  testWidgets('confirm password remains usable after entering a password', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(home: CreateChildAccountPage()));

    final fields = find.byType(TextFormField);
    await tester.tap(fields.at(2));
    await tester.enterText(fields.at(2), 'SecurePass123');
    await tester.pump();

    await tester.ensureVisible(fields.at(3));
    await tester.tap(fields.at(3));
    await tester.pumpAndSettle();
    await tester.enterText(fields.at(3), 'SecurePass123');
    await tester.pump();

    expect(
      tester.widget<TextFormField>(fields.at(3)).controller!.text,
      'SecurePass123',
    );
    expect(find.text('More than 8 characters'), findsOneWidget);
    expect(find.text('At least one uppercase letter'), findsOneWidget);
    expect(find.text('At least one number'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
