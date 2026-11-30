import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remindme/widgets/parent_child_selector.dart';

void main() {
  test('child accounts map their Firestore profile fields', () {
    final child = ParentChildAccount.fromData('child-123', {
      'name': 'Maya',
      'avatarId': 'female',
      'avatarBackground': 'mint',
    });

    expect(child.id, 'child-123');
    expect(child.name, 'Maya');
    expect(child.avatarId, 'female');
    expect(child.avatarBackground, 'mint');
  });

  testWidgets('four or fewer children use selectable chips', (tester) async {
    ParentChildAccount? selected;
    final children = _children(4);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ParentChildSelector(
            children: children,
            selectedChildId: children.first.id,
            onSelected: (child) => selected = child,
          ),
        ),
      ),
    );

    expect(find.byType(ChoiceChip), findsNWidgets(4));
    expect(find.byType(DropdownButton<String>), findsNothing);
    await tester.tap(find.text('Kid 2'));
    expect(selected?.id, 'child-2');
  });

  testWidgets('more than four children use a dropdown', (tester) async {
    ParentChildAccount? selected;
    final children = _children(5);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ParentChildSelector(
            children: children,
            selectedChildId: children.first.id,
            onSelected: (child) => selected = child,
          ),
        ),
      ),
    );

    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.byType(DropdownButton<String>), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kid 5').last);

    expect(selected?.id, 'child-5');
  });
}

List<ParentChildAccount> _children(int count) {
  return List.generate(
    count,
    (index) => ParentChildAccount(
      id: 'child-${index + 1}',
      name: 'Kid ${index + 1}',
      avatarId: 'person',
      avatarBackground: 'lavender',
    ),
  );
}
