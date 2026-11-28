import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:calc991/main.dart';
import 'package:calc991/state/calculator_state.dart';

void main() {
  testWidgets('type 2+3 and press =', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = CalculatorState();
    await tester.pumpWidget(
        ChangeNotifierProvider.value(value: state, child: const Calc991App()));
    for (final k in ['2', '+', '3', '=']) {
      await tester.tap((k == '=' ? find.text(k).last : find.text(k).first));
      await tester.pump();
    }
    expect(state.result?.text, '5');
  });
}
