import 'package:flutter/material.dart';

import '../../engine/calculator_engine.dart';
import '../../engine/solver.dart';

/// EQN mode: Polynomial (degree 2..5) & Linear System (2x2..4x4) grid solvers.
class EquationScreen extends StatefulWidget {
  const EquationScreen({super.key});
  @override
  State<EquationScreen> createState() => _EquationScreenState();
}

class _EquationScreenState extends State<EquationScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  // Polynomial state: degree 2..5, coeffs up to index 5 (highest first).
  int _deg = 2;
  final List<TextEditingController> _polyCtrls = [
    TextEditingController(text: '1'),
    TextEditingController(text: '-5'),
    TextEditingController(text: '6'),
    TextEditingController(text: '0'),
    TextEditingController(text: '0'),
    TextEditingController(text: '0'),
  ];
  String _polyOut = '';

  // Linear system state: size 2..4, [a_ij] and [b_i].
  int _sysSize = 2;
  late final List<List<TextEditingController>> _aCtrls;
  late final List<TextEditingController> _bCtrls;
  String _sysOut = '';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _aCtrls = [
      [
        TextEditingController(text: '2'),
        TextEditingController(text: '1'),
        TextEditingController(text: '0'),
        TextEditingController(text: '0'),
      ],
      [
        TextEditingController(text: '1'),
        TextEditingController(text: '-1'),
        TextEditingController(text: '0'),
        TextEditingController(text: '0'),
      ],
      [
        TextEditingController(text: '0'),
        TextEditingController(text: '0'),
        TextEditingController(text: '1'),
        TextEditingController(text: '0'),
      ],
      [
        TextEditingController(text: '0'),
        TextEditingController(text: '0'),
        TextEditingController(text: '0'),
        TextEditingController(text: '1'),
      ],
    ];
    _bCtrls = [
      TextEditingController(text: '5'),
      TextEditingController(text: '1'),
      TextEditingController(text: '0'),
      TextEditingController(text: '0'),
    ];
  }

  @override
  void dispose() {
    _tabs.dispose();
    for (final c in _polyCtrls) {
      c.dispose();
    }
    for (final row in _aCtrls) {
      for (final c in row) {
        c.dispose();
      }
    }
    for (final c in _bCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  double _parse(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? 0.0 : double.parse(t);
  }

  void _solvePoly() {
    try {
      final coeffs = [for (var i = 0; i <= _deg; i++) _parse(_polyCtrls[i])];
      final roots = polyRoots(coeffs);
      if (roots.isEmpty) {
        setState(() => _polyOut = 'No non-constant polynomial');
        return;
      }
      final lines = <String>[
        for (var i = 0; i < roots.length; i++) 'x${i + 1} = ${roots[i].toRect(10)}',
      ];
      if (_deg == 2 && coeffs[0] != 0) {
        final a = coeffs[0], b = coeffs[1], c = coeffs[2];
        final disc = b * b - 4 * a * c;
        final xv = -b / (2 * a);
        final yv = a * xv * xv + b * xv + c;
        lines.add('Δ = ${CalculatorEngine.formatNumber(disc, 10)}');
        lines.add(
          'Vertex (${CalculatorEngine.formatNumber(xv, 6)}, ${CalculatorEngine.formatNumber(yv, 6)})',
        );
      }
      setState(() => _polyOut = lines.join('\n'));
    } catch (_) {
      setState(() => _polyOut = 'Syntax ERROR');
    }
  }

  void _solveSys() {
    try {
      final n = _sysSize;
      final A = [
        for (var i = 0; i < n; i++) [for (var j = 0; j < n; j++) _parse(_aCtrls[i][j])],
      ];
      final b = [for (var i = 0; i < n; i++) _parse(_bCtrls[i])];
      final x = solveLinear(A, b);
      const names = ['x', 'y', 'z', 'w'];
      setState(() {
        _sysOut = x == null
            ? 'No unique solution'
            : [
                for (var i = 0; i < n; i++)
                  '${names[i]} = ${CalculatorEngine.formatNumber(x[i], 10)}',
              ].join('\n');
      });
    } catch (_) {
      setState(() => _sysOut = 'Syntax ERROR');
    }
  }

  String _termLabel(int index) {
    final p = _deg - index;
    final letter = String.fromCharCode('a'.codeUnitAt(0) + index);
    if (p == 0) return '$letter (const)';
    if (p == 1) return '$letter (x)';
    return '$letter (x^$p)';
  }

  @override
  Widget build(BuildContext context) {
    const varNames = ['x', 'y', 'z', 'w'];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Equations'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Polynomial'),
            Tab(text: 'Linear System'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Row(
                children: [
                  const Text('Degree: ', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 2, label: Text('2')),
                          ButtonSegment(value: 3, label: Text('3')),
                          ButtonSegment(value: 4, label: Text('4')),
                          ButtonSegment(value: 5, label: Text('5')),
                        ],
                        selected: {_deg},
                        onSelectionChanged: (s) => setState(() {
                          _deg = s.first;
                          _polyOut = '';
                        }),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i <= _deg; i++)
                    SizedBox(
                      width: 100,
                      child: TextField(
                        key: ValueKey('poly_c_$i'),
                        controller: _polyCtrls[i],
                        textAlign: TextAlign.center,
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: _termLabel(i),
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton(
                key: const ValueKey('eqn_solve_poly'),
                onPressed: _solvePoly,
                child: const Text('Solve polynomial'),
              ),
              const SizedBox(height: 14),
              SelectableText(
                _polyOut,
                key: const ValueKey('poly_output'),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 17),
              ),
            ],
          ),
          ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Row(
                children: [
                  const Text('Unknowns: ', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 2, label: Text('2×2')),
                          ButtonSegment(value: 3, label: Text('3×3')),
                          ButtonSegment(value: 4, label: Text('4×4')),
                        ],
                        selected: {_sysSize},
                        onSelectionChanged: (s) => setState(() {
                          _sysSize = s.first;
                          _sysOut = '';
                        }),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < _sysSize; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      for (var j = 0; j < _sysSize; j++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: TextField(
                              key: ValueKey('sys_${i}_$j'),
                              controller: _aCtrls[i][j],
                              textAlign: TextAlign.center,
                              keyboardType: const TextInputType.numberWithOptions(
                                signed: true,
                                decimal: true,
                              ),
                              decoration: InputDecoration(
                                labelText: varNames[j],
                                isDense: true,
                                border: const OutlineInputBorder(),
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                  horizontal: 4,
                                ),
                              ),
                            ),
                          ),
                        ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: Text('=', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      Expanded(
                        child: TextField(
                          key: ValueKey('sys_b_$i'),
                          controller: _bCtrls[i],
                          textAlign: TextAlign.center,
                          keyboardType: const TextInputType.numberWithOptions(
                            signed: true,
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'c',
                            isDense: true,
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 4,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              FilledButton(
                key: const ValueKey('eqn_solve_sys'),
                onPressed: _solveSys,
                child: const Text('Solve system'),
              ),
              const SizedBox(height: 14),
              SelectableText(
                _sysOut,
                key: const ValueKey('sys_output'),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 17),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
