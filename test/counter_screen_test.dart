import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:onyame_nkae/screens/counter_screen.dart';
import 'package:onyame_nkae/widgets/ninety_five_star_button.dart';

void main() {
  testWidgets('counter starts at 0 and increments on each tap', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CounterScreen()));

    expect(find.text('0'), findsOneWidget);

    await tester.tap(find.byType(CounterScreen));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byType(CounterScreen));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('reset button returns the counter to 0', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CounterScreen()));

    await tester.tap(find.byType(CounterScreen));
    await tester.tap(find.byType(CounterScreen));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.byTooltip('Reset counter'));
    await tester.pump();
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('star button shows 95 and handles taps', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NinetyFiveStarButton(onPressed: () => tapped = true),
        ),
      ),
    );

    expect(find.text('95'), findsOneWidget);

    await tester.tap(find.byType(NinetyFiveStarButton));
    expect(tapped, isTrue);
  });
}
