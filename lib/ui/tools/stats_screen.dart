import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../engine/calculator_engine.dart';
import '../../engine/graph_sampler.dart';
import '../../engine/stats.dart';
import '../graph_screen.dart';
import 'distribution_screen.dart';

/// STAT mode: interactive x / y / FREQ table editor, 1-Var summary,
/// 6 regression types, x̂/ŷ prediction, and scatter plot + regression curve.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});
  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatRowCtrls {
  final TextEditingController x;
  final TextEditingController y;
  final TextEditingController freq;
  _StatRowCtrls(String xv, String yv, [String fv = '1'])
      : x = TextEditingController(text: xv),
        y = TextEditingController(text: yv),
        freq = TextEditingController(text: fv);

  void dispose() {
    x.dispose();
    y.dispose();
    freq.dispose();
  }
}

class _StatsScreenState extends State<StatsScreen> {
  final List<_StatRowCtrls> _rows = [
    _StatRowCtrls('1', '2.1'),
    _StatRowCtrls('2', '3.9'),
    _StatRowCtrls('3', '6.2'),
    _StatRowCtrls('4', '7.8'),
    _StatRowCtrls('5', '10.1'),
  ];
  bool showFreq = false;
  String out = '';
  Regression? _lastReg;
  List<Pt> _scatterPts = [];
  GraphViewport _plotVp = GraphViewport(0, 6, 0, 12);
  final predXCtrl = TextEditingController();
  final predYCtrl = TextEditingController();
  String _predOut = '';

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    predXCtrl.dispose();
    predYCtrl.dispose();
    super.dispose();
  }

  String f(double v) => CalculatorEngine.formatNumber(v, 10);

  ({List<double> x, List<double> y, List<double>? freq}) _readData() {
    final xs = <double>[];
    final ys = <double>[];
    final fs = <double>[];
    for (final r in _rows) {
      final xt = r.x.text.trim();
      if (xt.isEmpty) continue;
      xs.add(double.parse(xt));
      final yt = r.y.text.trim();
      ys.add(yt.isEmpty ? 0.0 : double.parse(yt));
      final ft = r.freq.text.trim();
      fs.add(ft.isEmpty ? 1.0 : double.parse(ft));
    }
    return (x: xs, y: ys, freq: showFreq ? fs : null);
  }

  void _oneVar() {
    try {
      final d = _readData();
      final s = OneVar(d.x, freq: d.freq);
      _lastReg = null;
      _scatterPts = [];
      out = 'n = ${s.n}\nx̄ = ${f(s.mean)}\nΣx = ${f(s.sum)}\nΣx² = ${f(s.sumSq)}\n'
          'σx = ${f(s.popStd)}\nsx = ${f(s.sampleStd)}\nmin = ${f(s.min)}\nQ1 = ${f(s.q1)}\n'
          'Med = ${f(s.median)}\nQ3 = ${f(s.q3)}\nmax = ${f(s.max)}';
    } catch (_) {
      out = 'Syntax ERROR';
    }
    setState(() {});
  }

  void _reg(RegType t) {
    try {
      final d = _readData();
      final r = regress(t, d.x, d.y, freq: d.freq);
      _lastReg = r;
      _scatterPts = [for (var i = 0; i < d.x.length; i++) Pt(d.x[i], d.y[i])];
      final minX = d.x.reduce(math.min), maxX = d.x.reduce(math.max);
      final minY = d.y.reduce(math.min), maxY = d.y.reduce(math.max);
      final dx = math.max(1.0, (maxX - minX) * 0.2);
      final dy = math.max(1.0, (maxY - minY) * 0.2);
      _plotVp = GraphViewport(minX - dx, maxX + dx, minY - dy, maxY + dy);

      const names = ['a', 'b', 'c'];
      out = '${t.name} regression\n'
          '${[for (var i = 0; i < r.coef.length; i++) '${names[i]} = ${f(r.coef[i])}'].join('\n')}\n'
          'r = ${f(r.r)}  (r² = ${f(r.r * r.r)})';
    } catch (_) {
      _lastReg = null;
      _scatterPts = [];
      out = 'Math ERROR';
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistics'),
        actions: [
          IconButton(
            tooltip: 'Distributions',
            icon: const Icon(Icons.ssid_chart),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DistributionScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Toggle FREQ column',
            icon: Icon(showFreq ? Icons.view_column : Icons.view_column_outlined),
            onPressed: () => setState(() => showFreq = !showFreq),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Row(
            children: [
              const Expanded(child: Text('x', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold))),
              const Expanded(child: Text('y', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold))),
              if (showFreq)
                const Expanded(child: Text('FREQ', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold))),
              const SizedBox(width: 40),
            ],
          ),
          const SizedBox(height: 4),
          for (var i = 0; i < _rows.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: TextField(
                        key: ValueKey('stat_x_$i'),
                        controller: _rows[i].x,
                        textAlign: TextAlign.center,
                        keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                        decoration: const InputDecoration(isDense: true, border: OutlineInputBorder(), contentPadding: EdgeInsets.all(6)),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: TextField(
                        key: ValueKey('stat_y_$i'),
                        controller: _rows[i].y,
                        textAlign: TextAlign.center,
                        keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                        decoration: const InputDecoration(isDense: true, border: OutlineInputBorder(), contentPadding: EdgeInsets.all(6)),
                      ),
                    ),
                  ),
                  if (showFreq)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: TextField(
                          key: ValueKey('stat_f_$i'),
                          controller: _rows[i].freq,
                          textAlign: TextAlign.center,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(isDense: true, border: OutlineInputBorder(), contentPadding: EdgeInsets.all(6)),
                        ),
                      ),
                    ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: _rows.length <= 2
                        ? null
                        : () => setState(() {
                              _rows[i].dispose();
                              _rows.removeAt(i);
                            }),
                  ),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey('stat_add_row'),
              onPressed: () => setState(() => _rows.add(_StatRowCtrls('', ''))),
              icon: const Icon(Icons.add),
              label: const Text('Add Row'),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              FilledButton(onPressed: _oneVar, child: const Text('1-Var')),
              for (final t in RegType.values)
                OutlinedButton(onPressed: () => _reg(t), child: Text(t.name)),
            ],
          ),
          const SizedBox(height: 12),
          if (out.isNotEmpty)
            SelectableText(
              out,
              key: const ValueKey('stat_output'),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 16),
            ),
          if (_lastReg != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('stat_pred_x'),
                    controller: predXCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(signed: true, decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'x → ŷ',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                OutlinedButton(
                  key: const ValueKey('stat_calc_yhat'),
                  onPressed: () {
                    final xv = double.tryParse(predXCtrl.text.trim());
                    setState(() {
                      _predOut = xv == null
                          ? 'Invalid x'
                          : 'ŷ = ${f(_lastReg!.predict(xv))}';
                    });
                  },
                  child: const Text('ŷ'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    key: const ValueKey('stat_pred_y'),
                    controller: predYCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(signed: true, decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'y → x̂',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                OutlinedButton(
                  key: const ValueKey('stat_calc_xhat'),
                  onPressed: () {
                    final yv = double.tryParse(predYCtrl.text.trim());
                    if (yv == null) {
                      setState(() => _predOut = 'Invalid y');
                      return;
                    }
                    final xs = _lastReg!.predictAllX(yv);
                    setState(() {
                      _predOut = xs.isEmpty
                          ? 'No real x̂'
                          : 'x̂ = ${xs.map(f).join(', ')}';
                    });
                  },
                  child: const Text('x̂'),
                ),
              ],
            ),
            if (_predOut.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: SelectableText(
                  _predOut,
                  key: const ValueKey('stat_pred_output'),
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 15),
                ),
              ),
          ],
          if (_lastReg != null && _scatterPts.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 220,
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).dividerColor),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: CustomPaint(
                    key: const ValueKey('stat_scatter_plot'),
                    painter: GraphPainter(
                      [GraphDef(GraphKind.cartesian, _lastReg!.toExpression())],
                      _plotVp,
                      null,
                      Theme.of(context).colorScheme.onSurface,
                      scatterPoints: _scatterPts,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
