import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remindme/app_theme.dart';
import 'package:remindme/screens/account_settings_page.dart';
import 'package:remindme/screens/parent_home_page.dart';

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

  testWidgets('color theme dropdown is aligned in a settings list row', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: AccountSettingsPage(name: 'Aleeza')),
    );

    final themeRow = find.ancestor(
      of: find.text('Color theme'),
      matching: find.byType(ListTile),
    );
    expect(themeRow, findsOneWidget);
    expect(
      find.descendant(
        of: themeRow,
        matching: find.byType(DropdownButton<AppPalette>),
      ),
      findsOneWidget,
    );
  });

  testWidgets('parent profile groups child account actions above settings', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(home: ParentHomePage(name: 'Aleeza')),
    );
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();

    expect(find.text('Child account'), findsOneWidget);
    expect(find.text('Create child account'), findsOneWidget);
    expect(find.text('Manage accounts'), findsOneWidget);
    expect(find.text('Account settings'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);

    final childHeaderY = tester.getTopLeft(find.text('Child account')).dy;
    final createButtonY = tester
        .getTopLeft(find.text('Create child account'))
        .dy;
    final manageButtonY = tester.getTopLeft(find.text('Manage accounts')).dy;
    final settingsButtonY = tester.getTopLeft(find.text('Account settings')).dy;
    final logoutButtonY = tester.getTopLeft(find.text('Log out')).dy;
    expect(
      childHeaderY < createButtonY &&
          createButtonY < manageButtonY &&
          manageButtonY < settingsButtonY &&
          settingsButtonY < logoutButtonY,
      isTrue,
    );
  });
}
