import 'package:calc991/engine/calculator_engine.dart';
import 'package:calc991/engine/constants.dart';
import 'package:calc991/engine/units.dart';
import 'package:calc991/state/calculator_state.dart';
import 'package:calc991/ui/tools/constants_screen.dart';
import 'package:calc991/ui/tools/units_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('40 CODATA 2018 physical constants are complete and unique', () {
    expect(physicalConstants.length, 40);
    final symbols = physicalConstants.map((c) => c.symbol).toSet();
    expect(symbols.length, 40);

    // Spot check CODATA 2018 exact / NIST reference values
    final bySym = {for (final c in physicalConstants) c.symbol: c};
    expect(bySym['c0']!.value, 299792458);
    expect(bySym['h']!.value, closeTo(6.62607015e-34, 1e-42));
    expect(bySym['e']!.value, closeTo(1.602176634e-19, 1e-28));
    expect(bySym['KJ']!.value, closeTo(4.835978484e14, 1e5));
    expect(bySym['RK']!.value, closeTo(25812.80745, 1e-5));
    expect(bySym['μB']!.value, closeTo(9.2740100783e-24, 1e-33));
    expect(bySym['λC']!.value, closeTo(2.42631023867e-12, 1e-22));
  });

  test('Full unit conversion registry has 128+ units and accurate conversions', () {
    expect(unitCategories.length, 20);
    expect(totalUnitCount, greaterThanOrEqualTo(128));

    expect(convertUnit(1, 'Length (m)', 'mi', 'm'), closeTo(1609.344, 1e-9));
    expect(convertUnit(100, 'Temperature', 'C', 'F'), closeTo(212, 1e-9));
    expect(convertUnit(0, 'Temperature', 'C', 'K'), closeTo(273.15, 1e-9));
    expect(convertUnit(1, 'Pressure (Pa)', 'atm', 'kPa'), closeTo(101.325, 1e-9));
    expect(convertUnit(1, 'Energy (J)', 'kWh', 'J'), closeTo(3.6e6, 1e-6));
    expect(convertUnit(10, 'Fuel Consumption', 'km/L', 'L/100km'), closeTo(10, 1e-9));
    expect(convertUnit(1, 'Digital Data (B)', 'KiB', 'B'), closeTo(1024, 1e-9));
  });

  testWidgets('ConstantsScreen inserts constant into CalculatorState',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = CalculatorState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: ConstantsScreen()),
      ),
    );

    await tester.enterText(find.byKey(const ValueKey('const_search')), 'Planck');
    await tester.pump();
    await tester.tap(find.text('Planck constant (h)'));
    await tester.pump();

    expect(state.expression, contains('6.62607015E-34'));
    final engine = CalculatorEngine();
    expect(engine.evaluate('${state.expression}*1').value!,
        closeTo(6.62607015e-34, 1e-42));
  });

  testWidgets('UnitsScreen converts and inserts into CalculatorState',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = CalculatorState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: UnitsScreen()),
      ),
    );

    await tester.enterText(find.byKey(const ValueKey('unit_value')), '2');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('unit_insert')));
    await tester.pump();

    expect(double.parse(state.expression), closeTo(0.002, 1e-9));
  });
}
