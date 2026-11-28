import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../engine/calculator_engine.dart';
import '../../engine/evaluator.dart';
import '../../engine/graph_analysis.dart';
import '../../engine/graph_sampler.dart';
import '../../state/calculator_state.dart';
import '../graph_screen.dart';

/// TABLE mode: evaluate f(x) and optional g(x) over [start, end] by [step].
class TableScreen extends StatefulWidget {
  const TableScreen({super.key});

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends State<TableScreen> {
  final fCtrl = TextEditingController(text: 'x^2 - 2');
  final gCtrl = TextEditingController(text: 'x + 1');
  final startCtrl = TextEditingController(text: '-3');
  final endCtrl = TextEditingController(text: '3');
  final stepCtrl = TextEditingController(text: '1');

  List<TableRowEntry> rows = [];
  String? error;
  bool _initialized = false;

  AngleMode _readAngle() {
    try {
      return context.read<CalculatorState>().angle;
    } catch (_) {
      return AngleMode.rad;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _generate();
    }
  }

  @override
  void dispose() {
    fCtrl.dispose();
    gCtrl.dispose();
    startCtrl.dispose();
    endCtrl.dispose();
    stepCtrl.dispose();
    super.dispose();
  }

  void _generate() {
    final angle = _readAngle();
    try {
      final start = double.parse(startCtrl.text.trim());
      final end = double.parse(endCtrl.text.trim());
      final step = double.parse(stepCtrl.text.trim());
      final computed = generateFunctionTable(
        fCtrl.text,
        gExpr: gCtrl.text.trim().isEmpty ? null : gCtrl.text,
        start: start,
        end: end,
        step: step,
        angle: angle,
      );
      setState(() {
        rows = computed;
        error = null;
      });
    } on CalcError catch (e) {
      setState(() {
        error = e.message;
        rows = [];
      });
    } catch (_) {
      setState(() {
        error = 'Invalid range or expression';
        rows = [];
      });
    }
  }

  String _fmt(double? v) =>
      v == null ? 'ERROR' : CalculatorEngine.formatNumber(v, 7);

  @override
  Widget build(BuildContext context) {
    final hasG = gCtrl.text.trim().isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Table'),
        actions: [
          IconButton(
            tooltip: 'Plot in Graph',
            icon: const Icon(Icons.show_chart),
            onPressed: () {
              final defs = <GraphDef>[
                if (fCtrl.text.trim().isNotEmpty)
                  GraphDef(GraphKind.cartesian, fCtrl.text.trim()),
                if (gCtrl.text.trim().isNotEmpty)
                  GraphDef(GraphKind.cartesian, gCtrl.text.trim()),
              ];
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => GraphScreen(initialGraphs: defs)),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('table_f'),
                    controller: fCtrl,
                    decoration: const InputDecoration(labelText: 'f(x) =', isDense: true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    key: const ValueKey('table_g'),
                    controller: gCtrl,
                    decoration: const InputDecoration(labelText: 'g(x) = (optional)', isDense: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('table_start'),
                    controller: startCtrl,
                    keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                    decoration: const InputDecoration(labelText: 'Start', isDense: true),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    key: const ValueKey('table_end'),
                    controller: endCtrl,
                    keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                    decoration: const InputDecoration(labelText: 'End', isDense: true),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    key: const ValueKey('table_step'),
                    controller: stepCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Step', isDense: true),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const ValueKey('table_generate'),
                  onPressed: () => _generate(),
                  child: const Text('Table'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(error!, style: const TextStyle(color: Colors.red)),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Row(
                children: [
                  const Expanded(child: Text('x', style: TextStyle(fontWeight: FontWeight.bold))),
                  const Expanded(child: Text('f(x)', style: TextStyle(fontWeight: FontWeight.bold))),
                  if (hasG)
                    const Expanded(child: Text('g(x)', style: TextStyle(fontWeight: FontWeight.bold))),
                ],
              ),
            ),
            Expanded(
              child: rows.isEmpty
                  ? const Center(child: Text('No table rows'))
                  : ListView.separated(
                      itemCount: rows.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final r = rows[i];
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          child: Row(
                            children: [
                              Expanded(child: Text(_fmt(r.x), style: const TextStyle(fontFamily: 'monospace'))),
                              Expanded(child: Text(_fmt(r.fx), style: const TextStyle(fontFamily: 'monospace'))),
                              if (hasG)
                                Expanded(child: Text(_fmt(r.gx), style: const TextStyle(fontFamily: 'monospace'))),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
