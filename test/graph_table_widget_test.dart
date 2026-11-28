import 'package:calc991/engine/graph_sampler.dart';
import 'package:calc991/state/calculator_state.dart';
import 'package:calc991/ui/graph_screen.dart';
import 'package:calc991/ui/tools/table_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('GraphScreen Roots, Min/Max, and Intersect overlays work',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GraphScreen(
          initialGraphs: [
            GraphDef(GraphKind.cartesian, 'x^2'),
            GraphDef(GraphKind.cartesian, 'x+2'),
          ],
        ),
      ),
    );

    await tester.tap(find.text('Roots'));
    await tester.pump();
    expect(find.textContaining('Root (0'), findsOneWidget);

    await tester.tap(find.text('Min/Max'));
    await tester.pump();
    expect(find.textContaining('Min (0'), findsOneWidget);

    await tester.tap(find.text('Intersect'));
    await tester.pump();
    expect(find.textContaining('Intersect (-1'), findsOneWidget);
    expect(find.textContaining('Intersect (2'), findsOneWidget);

    await tester.tap(find.text('Clear'));
    await tester.pump();
    expect(find.textContaining('Intersect'), findsOneWidget); // chip still exists
    expect(find.textContaining('Intersect (2'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TableScreen generates f(x) and g(x) rows and plots in Graph',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = CalculatorState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: TableScreen()),
      ),
    );

    await tester.enterText(find.byKey(const ValueKey('table_f')), 'x^2');
    await tester.enterText(find.byKey(const ValueKey('table_g')), '2*x');
    await tester.enterText(find.byKey(const ValueKey('table_start')), '0');
    await tester.enterText(find.byKey(const ValueKey('table_end')), '2');
    await tester.enterText(find.byKey(const ValueKey('table_step')), '1');
    await tester.tap(find.byKey(const ValueKey('table_generate')));
    await tester.pump();

    expect(find.text('4'), findsWidgets);
    await tester.tap(find.byIcon(Icons.show_chart));
    await tester.pumpAndSettle();
    expect(find.byType(GraphScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
