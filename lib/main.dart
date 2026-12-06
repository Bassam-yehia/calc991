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

/// The calculator's light/dark theme. [fontFamily] is only passed by the
/// screenshot harness so rendered goldens use a real font instead of the
/// test font.
ThemeData calc991Theme(Brightness brightness, {String? fontFamily}) {
  const seed = Color(0xFF0F6E62);
  final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
  final isDark = brightness == Brightness.dark;
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: fontFamily,
    scaffoldBackgroundColor: isDark
        ? const Color(0xFF14181D)
        : const Color(0xFFF3F5F8),
    appBarTheme: AppBarTheme(
      backgroundColor: isDark
          ? const Color(0xFF14181D)
          : const Color(0xFFF3F5F8),
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

class Calc991App extends StatelessWidget {
  const Calc991App({super.key});

  ThemeData _theme(Brightness brightness) {
    return calc991Theme(brightness);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calc 991',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: const CalculatorScreen(),
    );
  }
}
