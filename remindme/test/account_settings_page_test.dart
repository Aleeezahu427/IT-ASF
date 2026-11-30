import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remindme/app_theme.dart';
import 'package:remindme/screens/account_settings_page.dart';
import 'package:remindme/screens/child_home_page.dart';
import 'package:remindme/screens/parent_home_page.dart';
import 'package:remindme/widgets/profile_editor_card.dart';

void main() {
  testWidgets('parent and child home greetings omit the tagline and wave', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: ParentHomePage(name: 'Aleeza', demoMode: true)),
    );
    expect(find.text('Hi, Aleeza!'), findsOneWidget);
    expect(find.text('A little support makes a big difference.'), findsNothing);
    expect(find.text('Hi, Aleeza! 👋'), findsNothing);

    await tester.pumpWidget(
      const MaterialApp(home: ChildHomePage(name: 'Aleeza', demoMode: true)),
    );
    expect(find.text('Hi, Aleeza!'), findsOneWidget);
    expect(find.text('Hi, Aleeza! 👋'), findsNothing);
  });

  testWidgets(
    'password confirmation can close without using a disposed controller',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MaterialApp(home: AccountSettingsPage()));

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
      await tester.pumpWidget(const MaterialApp(home: AccountSettingsPage()));

      await tester.tap(find.text('Change password'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Current123');
      await tester.enterText(fields.at(1), 'NewPassword1');
      await tester.enterText(fields.at(2), 'NewPassword1');
      await tester.tap(find.text('Update password'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('new password field can toggle visibility', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AccountSettingsPage()));

    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();

    final newPasswordField = find.byType(TextFormField).at(1);
    final editableField = find.descendant(
      of: newPasswordField,
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(editableField).obscureText, isTrue);

    await tester.tap(find.byIcon(Icons.visibility_off));
    await tester.pumpAndSettle();

    expect(tester.widget<EditableText>(editableField).obscureText, isFalse);
  });

  testWidgets('color theme dropdown is under app settings in parent profile', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(home: ParentHomePage(name: 'Aleeza')),
    );
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();

    expect(find.text('App settings'), findsOneWidget);
    expect(find.text('Appearance'), findsNothing);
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

  testWidgets('account settings no longer contains profile name editing', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AccountSettingsPage()));

    expect(find.text('Profile'), findsNothing);
    expect(find.text('Save name'), findsNothing);
    expect(find.text('Appearance'), findsNothing);
    expect(find.text('Color theme'), findsNothing);
  });

  testWidgets('profile card lets users edit their name', (tester) async {
    var changedName = '';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileEditorCard(
            initialName: 'Aleeza',
            onNameChanged: (name) => changedName = name,
            demoMode: true,
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Edit name'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Avery');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(changedName, 'Avery');
    expect(find.text('Avery'), findsOneWidget);
  });

  testWidgets('avatar editor offers gender avatars and colors', (tester) async {
    await tester.binding.setSurfaceSize(const Size(374, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfileEditorCard(
            initialName: 'Aleeza',
            onNameChanged: _ignoreProfileName,
            demoMode: true,
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Edit profile picture'));
    await tester.pumpAndSettle();
    expect(find.text('Male'), findsNothing);
    expect(find.text('Female'), findsNothing);
    expect(find.byTooltip('Male'), findsOneWidget);
    expect(find.byTooltip('Female'), findsOneWidget);
    expect(find.byTooltip('Rabbit'), findsNothing);
    expect(find.text('Choose from library'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Female'));
    await tester.drag(find.byType(ListView).last, const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sky'));
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save avatar'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.face_3_outlined), findsOneWidget);
    expect(
      tester.widget<CircleAvatar>(find.byType(CircleAvatar)).backgroundColor,
      const Color(0xFFDCE8F7),
    );
    expect(tester.takeException(), isNull);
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
    expect(find.text('Manage child accounts'), findsOneWidget);
    expect(find.text('Manage accounts'), findsNothing);
    expect(find.text('Account settings'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);

    final childHeaderY = tester.getTopLeft(find.text('Child account')).dy;
    final createButtonY = tester
        .getTopLeft(find.text('Create child account'))
        .dy;
    final manageButtonY = tester
        .getTopLeft(find.text('Manage child accounts'))
        .dy;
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

void _ignoreProfileName(String _) {}
