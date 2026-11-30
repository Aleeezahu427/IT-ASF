import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remindme/screens/account_settings_page.dart';

void main() {
  testWidgets(
    'password confirmation can close without using a disposed controller',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        const MaterialApp(home: AccountSettingsPage(name: 'Aleeza')),
      );

      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).last, 'Password123');
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'password change dialog closes without using disposed controllers',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: AccountSettingsPage(name: 'Aleeza')),
      );

      await tester.tap(find.text('Change password'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(1), 'Current123');
      await tester.enterText(fields.at(2), 'NewPassword1');
      await tester.enterText(fields.at(3), 'NewPassword1');
      await tester.tap(find.text('Update password'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('new password field can toggle visibility', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AccountSettingsPage(name: 'Aleeza')),
    );

    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();

    final newPasswordField = find.byType(TextFormField).at(2);
    final editableField = find.descendant(
      of: newPasswordField,
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(editableField).obscureText, isTrue);

    await tester.tap(find.byIcon(Icons.visibility_off));
    await tester.pumpAndSettle();

    expect(tester.widget<EditableText>(editableField).obscureText, isFalse);
  });

  testWidgets('settings includes child account management', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AccountSettingsPage(name: 'Aleeza', showChildAccounts: true),
      ),
    );

    expect(find.text('Child accounts'), findsOneWidget);
    expect(find.text('Manage accounts'), findsOneWidget);
  });
}
