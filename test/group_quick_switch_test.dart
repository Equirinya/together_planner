import 'package:couple_planner/features/groups/widgets/group_quick_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a tap on More still opens More; holding opens the switcher', (tester) async {
    var tapped = false;
    String? switchedTo;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomRight,
          child: InkWell(
            onTap: () => tapped = true,
            child: GroupQuickSwitch(
              groups: const [('a', 'Home'), ('b', 'Work')],
              selectedGroup: 'a',
              onSelect: (id) => switchedTo = id,
              child: const Icon(Icons.menu),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pump();
    expect(tapped, isTrue);
    expect(find.text('Work'), findsNothing);

    tapped = false;
    final hand = await tester.startGesture(tester.getCenter(find.byIcon(Icons.menu)));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Work'), findsOneWidget);
    await hand.moveTo(tester.getCenter(find.text('Work')));
    await tester.pump();
    await hand.up();
    await tester.pump();
    expect(switchedTo, 'b');
    expect(tapped, isFalse);
    expect(find.text('Work'), findsNothing);
  });

  testWidgets('with a single group, holding does nothing', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: GroupQuickSwitch(
          groups: const [('a', 'Home')],
          selectedGroup: 'a',
          onSelect: (_) {},
          child: const Icon(Icons.menu),
        ),
      ),
    ));
    await tester.longPress(find.byIcon(Icons.menu));
    await tester.pump();
    expect(find.text('Home'), findsNothing);
  });
}
