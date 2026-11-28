import 'package:calc991/main.dart';
import 'package:calc991/state/calculator_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('2D fraction template navigation and evaluation on phone size',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = CalculatorState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: state, child: const Calc991App()),
    );

    // Tap 1, □/□, 2, ▼? (actually 1 then □/□ drops cursor into den), type 2, ▶, +, 3, □/□, 2, =
    await tester.tap(find.text('1').first);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('nav_frac')));
    await tester.pump();
    await tester.tap(find.text('2').first);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('nav_right')));
    await tester.pump();
    await tester.tap(find.text('+').first);
    await tester.pump();
    await tester.tap(find.text('3').first);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('nav_frac')));
    await tester.pump();
    await tester.tap(find.text('2').first);
    await tester.pump();
    await tester.tap(find.text('=').last);
    await tester.pump();

    expect(state.result?.text, '2');
    expect(tester.takeException(), isNull);
  });

  testWidgets('arrow keys move cursor inside fraction numerator/denominator',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = CalculatorState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: state, child: const Calc991App()),
    );

    await tester.tap(find.byKey(const ValueKey('nav_frac')));
    await tester.pump();
    await tester.tap(find.text('5').first);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('nav_down')));
    await tester.pump();
    await tester.tap(find.text('2').first);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('nav_up')));
    await tester.pump();
    await tester.tap(find.text('0').first);
    await tester.pump();

    expect(state.expression, '((50)/(2))');
    await tester.tap(find.text('=').last);
    await tester.pump();
    expect(state.result?.text, '25');

    // Hardware arrow key exits result mode into editor
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(state.result, isNull);
  });
}
