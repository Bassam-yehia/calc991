import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/calculator_engine.dart';
import '../state/calculator_state.dart';
import 'tools/base_screen.dart';
import 'tools/distribution_screen.dart';
import 'tools/equation_screen.dart';
import 'tools/matrix_screen.dart';
import 'tools/stats_screen.dart';
import 'tools/table_screen.dart';

Future<void> showModeSheet(BuildContext context) {
  final state = context.read<CalculatorState>();
  final items = <(CalcMode, String, String, IconData)>[
    (CalcMode.comp, '1: COMP', 'General & CAS', Icons.calculate),
    (CalcMode.cmplx, '2: CMPLX', 'Complex a+bi / r∠θ', Icons.change_history),
    (CalcMode.stat, '3: STAT', 'Statistics & Plots', Icons.bar_chart),
    (CalcMode.base, '4: BASE-N', 'BIN / OCT / DEC / HEX', Icons.numbers),
    (CalcMode.eqn, '5: EQN', 'Poly & Systems', Icons.functions),
    (CalcMode.matrix, '6: MATRIX', 'Matrices & Eigen', Icons.grid_on),
    (CalcMode.table, '7: TABLE', 'f(x), g(x) Tables', Icons.table_chart),
    (CalcMode.vector, '8: VECTOR', '2D/3D Vectors', Icons.north_east),
    (CalcMode.dist, '9: DIST', 'Distributions', Icons.ssid_chart),
  ];

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetCtx) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('MODE', style: Theme.of(sheetCtx).textTheme.titleMedium),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.55,
            children: [
              for (final item in items)
                _ModeTile(
                  selected: state.mode == item.$1,
                  title: item.$2,
                  subtitle: item.$3,
                  icon: item.$4,
                  onTap: () {
                    state.setMode(item.$1);
                    Navigator.pop(sheetCtx);
                    final Widget? route = switch (item.$1) {
                      CalcMode.stat => const StatsScreen(),
                      CalcMode.base => const BaseScreen(),
                      CalcMode.eqn => const EquationScreen(),
                      CalcMode.matrix => const MatrixScreen(),
                      CalcMode.vector => const MatrixScreen(initialVectorTab: true),
                      CalcMode.table => const TableScreen(),
                      CalcMode.dist => const DistributionScreen(),
                      CalcMode.comp || CalcMode.cmplx => null,
                    };
                    if (route != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => route),
                      );
                    }
                  },
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _ModeTile extends StatelessWidget {
  final bool selected;
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _ModeTile({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.primaryContainer : scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: selected ? scheme.onPrimaryContainer : null),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(subtitle, style: TextStyle(fontSize: 9.5, color: Theme.of(context).hintColor)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
