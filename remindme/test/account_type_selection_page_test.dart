import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remindme/screens/account_type_selection_page.dart';

void main() {
  testWidgets('parent sign-in button appears above kid sign-in button', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: AccountTypeSelectionPage()),
    );

    final parentButton = find.text('Parent / Independent');
    final kidButton = find.text('I’m a kid');

    expect(
      tester.getTopLeft(parentButton).dy,
      lessThan(tester.getTopLeft(kidButton).dy),
    );
  });
}
