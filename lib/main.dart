import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'state/calculator_state.dart';
import 'ui/calculator_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = CalculatorState();
  await state.load();
  runApp(ChangeNotifierProvider.value(value: state, child: const Calc991App()));
}

class Calc991App extends StatelessWidget {
  const Calc991App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calc 991',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: ThemeData(colorSchemeSeed: Colors.blueGrey, useMaterial3: true),
      darkTheme: ThemeData(
          colorSchemeSeed: Colors.blueGrey, brightness: Brightness.dark, useMaterial3: true),
      home: const CalculatorScreen(),
    );
  }
}
