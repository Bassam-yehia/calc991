import 'package:calc991/engine/calculator_engine.dart';
import 'package:calc991/engine/evaluator.dart';
import 'package:calc991/engine/fraction.dart';
import 'package:calc991/state/calculator_state.dart';
import 'package:calc991/ui/calculator_screen.dart';
import 'package:calc991/ui/history_screen.dart';
import 'package:calc991/ui/tools/base_screen.dart';
import 'package:calc991/ui/tools/equation_screen.dart';
import 'package:calc991/ui/tools/stats_screen.dart';
import 'package:calc991/ui/widgets/math_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('rand(), Ran#, and randInt(a, b) evaluate without Syntax ERROR', () {
    final e = CalculatorEngine();
    for (var i = 0; i < 10; i++) {
      final r1 = e.evaluate('rand()');
      expect(r1.value, inInclusiveRange(0.0, 1.0));
      final r2 = e.evaluate('rand(');
      expect(r2.value, inInclusiveRange(0.0, 1.0));
      final r3 = e.evaluate('Ran#');
      expect(r3.value, inInclusiveRange(0.0, 1.0));
      final r4 = e.evaluate('randInt(1, 6)');
      expect(r4.value, inInclusiveRange(1.0, 6.0));
      expect(r4.value, r4.value!.roundToDouble());
    }
  });

  test('auto-closes trailing open parentheses while rejecting extra )', () {
    final e = CalculatorEngine();
    expect(e.evaluate('sin(30').text, '1/2');
    expect(e.evaluate('log(100').text, '2');
    expect(e.evaluate('2*(3+4').text, '14');
    expect(() => e.evaluate('2+3))'), throwsA(isA<CalcError>()));
  });

  test('S<=>D toggles Exact <-> Mixed <-> Decimal without mutating Ans', () {
    SharedPreferences.setMockInitialValues({});
    final s = CalculatorState();
    s.expression = '5';
    s.onAction('eq');
    expect(s.result?.text, '5');

    s.insertSnippet('+');
    s.insertSnippet('1');
    s.insertSnippet('/');
    s.insertSnippet('2');
    s.onAction('eq');
    expect(s.result?.text, '11/2');
    expect(s.engine.ans, closeTo(5.5, 1e-12));

    // Toggle Exact -> Mixed -> Decimal -> Exact; must NEVER become 6!
    s.toggleFormat();
    expect(s.result?.text, '5 1/2');
    expect(s.engine.ans, closeTo(5.5, 1e-12));

    s.toggleFormat();
    expect(s.result?.text, '5.5');
    expect(s.engine.ans, closeTo(5.5, 1e-12));

    s.toggleFormat();
    expect(s.result?.text, '11/2');
    expect(s.engine.ans, closeTo(5.5, 1e-12));
  });

  test('Complex Ans propagation and CMPLX mode square root of negative', () {
    SharedPreferences.setMockInitialValues({});
    final s = CalculatorState();

    // COMP mode rejects sqrt(-4)
    s.expression = 'sqrt(-4)';
    s.onAction('eq');
    expect(s.error, 'Math ERROR');

    // CMPLX mode evaluates sqrt(-4) = 2i
    s.setMode(CalcMode.cmplx);
    s.expression = 'sqrt(-4)';
    s.onAction('eq');
    expect(s.error, isNull);
    expect(s.result?.text, '2i');

    // Complex Ans preserved across follow-up expressions
    s.setMode(CalcMode.comp);
    s.expression = '1+2*i';
    s.onAction('eq');
    expect(s.result?.text, '1+2i');

    s.insertSnippet('+');
    s.insertSnippet('3');
    s.onAction('eq');
    expect(s.result?.text, '4+2i');
  });

  test('Exact trig quadrant values in DEG, RAD, and GRA', () {
    final e = CalculatorEngine();
    e.angle = AngleMode.deg;
    expect(e.evaluate('sin(180)').text, '0');
    expect(e.evaluate('cos(90)').text, '0');
    expect(e.evaluate('sin(30)').text, '1/2');
    expect(() => e.evaluate('tan(90)'), throwsA(isA<CalcError>()));

    e.angle = AngleMode.rad;
    expect(e.evaluate('sin(pi)').text, '0');
    expect(e.evaluate('cos(pi/2)').text, '0');
    expect(() => e.evaluate('tan(pi/2)'), throwsA(isA<CalcError>()));

    e.angle = AngleMode.gra;
    expect(e.evaluate('sin(200)').text, '0');
    expect(e.evaluate('cos(100)').text, '0');
    expect(() => e.evaluate('tan(100)'), throwsA(isA<CalcError>()));
  });

  test('DMS, Mixed Fraction template, ENG notation, and non-mutating preview', () {
    SharedPreferences.setMockInitialValues({});
    final s = CalculatorState();
    s.expression = '5';
    s.onAction('eq');
    expect(s.engine.ans, 5);

    // Non-mutating preview
    s.expression = '2+3*4';
    expect(s.previewResult?.text, '14');
    expect(s.engine.ans, 5);

    // DMS parsing and formatting
    expect(s.engine.evaluate('12°30°0°').value, closeTo(12.5, 1e-12));
    expect(formatDms(12.5).text, '12°30′0″');

    // ENG notation
    expect(formatEng(12500).text, '12.5×10^3');

    // Mixed fraction 2 1/3 = 7/3
    s.onAction('ac');
    s.insertSnippet('2');
    s.insertSnippet('mfrac(');
    s.insertSnippet('1');
    s.onAction('down');
    s.insertSnippet('3');
    s.onAction('eq');
    expect(s.result?.text, '7/3');
  });

  testWidgets('Light & Dark phone layout (360x640), live preview, DEL, OPTN, and ALPHA',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = CalculatorState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          darkTheme: ThemeData(
            colorSchemeSeed: Colors.blueGrey,
            brightness: Brightness.dark,
            useMaterial3: true,
          ),
          themeMode: ThemeMode.dark,
          home: const CalculatorScreen(),
        ),
      ),
    );
    expect(tester.takeException(), isNull);

    // Type 2 + 3 -> live preview renders without altering Ans
    await tester.tap(find.text('2').first);
    await tester.pump();
    await tester.tap(find.text('+').first);
    await tester.pump();
    await tester.tap(find.text('3').first);
    await tester.pump();
    expect(find.byKey(const ValueKey('live_preview')), findsOneWidget);
    expect(state.engine.ans, 0);

    await tester.tap(find.text('=').last);
    await tester.pump();
    expect(state.result?.text, '5');

    // Pressing DEL after '=' exits result back to expression editor cleanly
    await tester.tap(find.text('DEL'));
    await tester.pump();
    expect(state.result, isNull);
    expect(state.expression, '2+3');

    // Open OPTN catalog -> CAS -> expand(
    await tester.tap(find.byKey(const ValueKey('ctrl_optn')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'CAS'));
    await tester.pump();
    await tester.tap(find.text('expand('));
    await tester.pumpAndSettle();
    expect(state.expression, contains('expand('));

    // ALPHA variable insertion (ALPHA + (-) -> 'A')
    await tester.tap(find.text('AC'));
    await tester.pump();
    state.engine.storeVar('A', 7);
    await tester.tap(find.byKey(const ValueKey('ctrl_alpha')));
    await tester.pump();
    await tester.tap(find.text('(-)'));
    await tester.pump();
    await tester.tap(find.text('×').first);
    await tester.pump();
    await tester.tap(find.text('2').first);
    await tester.pump();
    await tester.tap(find.text('=').last);
    await tester.pump();
    expect(state.result?.text, '14');
    expect(tester.takeException(), isNull);
  });

  testWidgets('EquationScreen grid, BaseScreen hex arithmetic, Stats prediction & 2D History',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    // EquationScreen polynomial & linear system grids
    await tester.pumpWidget(const MaterialApp(home: EquationScreen()));
    await tester.tap(find.byKey(const ValueKey('eqn_solve_poly')));
    await tester.pump();
    final polyOut =
        tester.widget<SelectableText>(find.byKey(const ValueKey('poly_output'))).data!;
    expect(polyOut, contains('x1 = 2'));
    expect(polyOut, contains('x2 = 3'));
    expect(polyOut, contains('Δ = 1'));

    await tester.tap(find.text('Linear System'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('eqn_solve_sys')));
    await tester.pump();
    final sysOut =
        tester.widget<SelectableText>(find.byKey(const ValueKey('sys_output'))).data!;
    expect(sysOut, contains('x = 2'));
    expect(sysOut, contains('y = 1'));

    // BaseScreen HEX FF + 1 = 100 (DEC 256)
    await tester.pumpWidget(const MaterialApp(home: BaseScreen()));
    await tester.tap(find.text('HEX').first);
    await tester.pump();
    await tester.enterText(find.byKey(const ValueKey('base_val_a')), 'FF');
    await tester.enterText(find.byKey(const ValueKey('base_val_b')), '1');
    await tester.tap(find.byKey(const ValueKey('base_op_+')));
    await tester.pump();
    expect(find.text('256'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);

    // StatsScreen x -> yhat prediction
    await tester.pumpWidget(const MaterialApp(home: StatsScreen()));
    await tester.tap(find.text('linear'));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('stat_pred_x')),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(find.byKey(const ValueKey('stat_pred_x')), '6');
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('stat_calc_yhat')),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('stat_calc_yhat')));
    await tester.pump();
    final predOut =
        tester.widget<SelectableText>(find.byKey(const ValueKey('stat_pred_output'))).data!;
    expect(predOut, contains('ŷ ='));

    // HistoryScreen renders 2D MathText expressions
    SharedPreferences.setMockInitialValues({});
    final state = CalculatorState();
    state.insertSnippet('frac(');
    state.insertSnippet('1');
    state.onAction('down');
    state.insertSnippet('2');
    state.onAction('eq');
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    expect(find.byType(MathText), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
