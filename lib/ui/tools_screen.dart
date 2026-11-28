import 'package:flutter/material.dart';

import 'tools/base_screen.dart';
import 'tools/constants_screen.dart';
import 'tools/distribution_screen.dart';
import 'tools/equation_screen.dart';
import 'tools/matrix_screen.dart';
import 'tools/stats_screen.dart';
import 'tools/table_screen.dart';
import 'tools/units_screen.dart';

/// Mode menu (the MODE/MENU key of a real calculator).
class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = <(String, IconData, Widget)>[
      ('Table (f(x), g(x))', Icons.table_chart, const TableScreen()),
      ('Distributions (Normal/Binom/Poisson)', Icons.ssid_chart, const DistributionScreen()),
      ('Equations (poly, linear systems)', Icons.functions, const EquationScreen()),
      ('Matrix & Vector', Icons.grid_on, const MatrixScreen()),
      ('Statistics & Regression', Icons.bar_chart, const StatsScreen()),
      ('Base-N', Icons.numbers, const BaseScreen()),
      ('Unit conversion', Icons.straighten, const UnitsScreen()),
      ('Constants', Icons.science, const ConstantsScreen()),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Tools')),
      body: ListView(children: [
        for (final it in items)
          ListTile(
            leading: Icon(it.$2),
            title: Text(it.$1),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => it.$3)),
          ),
      ]),
    );
  }
}
