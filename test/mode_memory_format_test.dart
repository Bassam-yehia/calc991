import 'package:calc991/engine/calculator_engine.dart';
import 'package:calc991/engine/evaluator.dart';
import 'package:calc991/main.dart';
import 'package:calc991/state/calculator_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Fix, Sci, Norm 1, and Norm 2 formatting rules', () {
    expect(
      CalculatorEngine.formatWithMode(3.14159,
          mode: NumberFormatMode.fix, param: 2),
      '3.14',
    );
    expect(
      CalculatorEngine.formatWithMode(-0.0001,
          mode: NumberFormatMode.fix, param: 2),
      '0.00',
    );
    expect(
      CalculatorEngine.formatWithMode(1234.5,
          mode: NumberFormatMode.sci, param: 3),
      '1.23×10^3',
    );
    expect(
      CalculatorEngine.formatWithMode(0.005,
          mode: NumberFormatMode.norm1, param: 9),
      '5×10^-3',
    );
    expect(
      CalculatorEngine.formatWithMode(0.005,
          mode: NumberFormatMode.norm2, param: 9),
      '0.005',
    );
  });

  test('polar complex entry and output in DEG and RAD', () {
    final e = CalculatorEngine();
    e.angle = AngleMode.deg;
    final r1 = e.evaluate('2∠30 + 0');
    expect(r1.text, contains('+i'));
    // 2∠60° = 1 + sqrt(3)i
    final r2 = e.evaluate('2∠60');
    expect(r2.text, contains('1+1.732050808i'));

    e.complexFormat = ComplexFormat.polar;
    final r3 = e.evaluate('1+i');
    expect(r3.text, '1.414213562∠45');

    e.angle = AngleMode.rad;
    final r4 = e.evaluate('2∠0');
    expect(r4.text, '2∠0');
  });

  test('STO/RCL variables A..F, X, Y, M and persistence', () async {
    SharedPreferences.setMockInitialValues({});
    final s1 = CalculatorState();
    s1.expression = '7';
    s1.onAction('eq');
    s1.onAction('sto');
    s1.onMemorySlotTap('A');
    expect(s1.engine.memory['A'], 7);

    s1.expression = 'A*3';
    s1.onAction('eq');
    expect(s1.result?.text, '21');

    s1.onAction('mplus'); // M = 21
    s1.expression = '5';
    s1.onAction('eq');
    s1.onAction('mminus'); // M = 16
    expect(s1.engine.memory['M'], 16);

    s1.setNumberFormat(NumberFormatMode.fix, param: 3);
    s1.setMode(CalcMode.cmplx);

    // Wait briefly for async SharedPreferences write
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final s2 = CalculatorState();
    await s2.load();
    expect(s2.engine.memory['A'], 7);
    expect(s2.engine.memory['M'], 16);
    expect(s2.numberFormatMode, NumberFormatMode.fix);
    expect(s2.numberFormatParam, 3);
    expect(s2.mode, CalcMode.cmplx);
  });

  testWidgets('MODE sheet, SETUP sheet, and STO/RCL variable bar on phone size',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = CalculatorState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: state, child: const Calc991App()),
    );

    // Open MODE sheet and select 2: CMPLX
    await tester.tap(find.byIcon(Icons.grid_view));
    await tester.pumpAndSettle();
    expect(find.text('1: COMP'), findsOneWidget);
    expect(find.text('2: CMPLX'), findsOneWidget);
    await tester.tap(find.text('2: CMPLX'));
    await tester.pumpAndSettle();
    expect(state.mode, CalcMode.cmplx);

    // Open SETUP sheet, switch to Fix 2
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fix'));
    await tester.pump();
    expect(state.numberFormatMode, NumberFormatMode.fix);
    Navigator.pop(tester.element(find.text('SETUP').last));
    await tester.pumpAndSettle();

    // Calculate 5 -> STO -> B -> RCL -> B -> =
    await tester.tap(find.text('5').first);
    await tester.pump();
    await tester.tap(find.text('=').last);
    await tester.pump();
    expect(state.result?.text, '5.00');

    await tester.tap(find.text('STO'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('mem_slot_B')));
    await tester.pump();
    expect(state.engine.memory['B'], 5);
    expect(tester.takeException(), isNull);
  });
}
