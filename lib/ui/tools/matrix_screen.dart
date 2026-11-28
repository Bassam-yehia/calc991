import 'package:flutter/material.dart';

import '../../engine/calculator_engine.dart';
import '../../engine/matrix.dart';

/// Interactive 2D Grid Matrix (MatA/MatB/MatC/MatAns) & Vector (VecA/VecB) editor.
class MatrixScreen extends StatefulWidget {
  final bool initialVectorTab;
  const MatrixScreen({super.key, this.initialVectorTab = false});

  @override
  State<MatrixScreen> createState() => _MatrixScreenState();
}

class _MatrixScreenState extends State<MatrixScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  // Matrix slots A, B, C (up to 4x4 in grid editor) + MatAns
  final List<int> _rows = [2, 2, 2];
  final List<int> _cols = [2, 2, 2];
  late final List<List<List<TextEditingController>>> _matCtrls;
  int _activeMat = 0; // 0=A, 1=B, 2=C
  Matrix? _matAns;

  // Vector slots A, B (2D or 3D)
  final List<int> _vecDims = [3, 3];
  late final List<List<TextEditingController>> _vecCtrls;
  int _activeVec = 0; // 0=A, 1=B

  String output = '';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialVectorTab ? 1 : 0,
    );
    _matCtrls = [
      for (var m = 0; m < 3; m++)
        [
          for (var r = 0; r < 4; r++)
            [
              for (var c = 0; c < 4; c++)
                TextEditingController(
                  text: m == 0
                      ? '${r * 2 + c + 1}'
                      : m == 1
                          ? (r == c ? '1' : '0')
                          : '0',
                ),
            ],
        ],
    ];
    _vecCtrls = [
      [
        TextEditingController(text: '1'),
        TextEditingController(text: '2'),
        TextEditingController(text: '3'),
      ],
      [
        TextEditingController(text: '4'),
        TextEditingController(text: '5'),
        TextEditingController(text: '6'),
      ],
    ];
  }

  @override
  void dispose() {
    _tabs.dispose();
    for (final m in _matCtrls) {
      for (final row in m) {
        for (final c in row) {
          c.dispose();
        }
      }
    }
    for (final v in _vecCtrls) {
      for (final c in v) {
        c.dispose();
      }
    }
    super.dispose();
  }

  Matrix _readMat(int idx) {
    final r = _rows[idx], c = _cols[idx];
    return Matrix([
      for (var i = 0; i < r; i++)
        [
          for (var j = 0; j < c; j++)
            double.parse(_matCtrls[idx][i][j].text.trim().isEmpty
                ? '0'
                : _matCtrls[idx][i][j].text.trim()),
        ],
    ]);
  }

  void _writeMat(int idx, Matrix m) {
    final r = m.rows.clamp(1, 4);
    final c = m.cols.clamp(1, 4);
    setState(() {
      _rows[idx] = r;
      _cols[idx] = c;
      for (var i = 0; i < r; i++) {
        for (var j = 0; j < c; j++) {
          final v = m.at(i, j);
          _matCtrls[idx][i][j].text =
              v == v.roundToDouble() ? v.toInt().toString() : v.toString();
        }
      }
    });
  }

  Vec _readVec(int idx) {
    final d = _vecDims[idx];
    return Vec([
      for (var i = 0; i < d; i++)
        double.parse(_vecCtrls[idx][i].text.trim().isEmpty
            ? '0'
            : _vecCtrls[idx][i].text.trim()),
    ]);
  }

  void _runMat(String op) {
    try {
      final A = _readMat(0);
      final B = _readMat(1);
      final cur = _readMat(_activeMat);
      switch (op) {
        case 'A+B':
          _matAns = A + B;
          output = _matAns.toString();
        case 'A−B':
          _matAns = A - B;
          output = _matAns.toString();
        case 'A×B':
          _matAns = A * B;
          output = _matAns.toString();
        case 'det':
          output = 'det = ${CalculatorEngine.formatNumber(cur.determinant, 10)}';
        case 'inv':
          _matAns = cur.inverse;
          output = _matAns.toString();
        case 'T':
          _matAns = cur.transpose;
          output = _matAns.toString();
        case 'M²':
          _matAns = cur.pow(2);
          output = _matAns.toString();
        case 'M³':
          _matAns = cur.pow(3);
          output = _matAns.toString();
        case 'rref':
          _matAns = cur.rref;
          output = _matAns.toString();
        case 'rank':
          output = 'rank = ${cur.rank}\ntrace = ${cur.rows == cur.cols ? CalculatorEngine.formatNumber(cur.trace, 10) : 'N/A'}';
        case 'Eigen':
          final eigs = cur.eigenvalues;
          output = [
            for (var i = 0; i < eigs.length; i++) 'λ${i + 1} = ${eigs[i].toRect(10)}',
          ].join('\n');
        case 'LU':
          final dec = cur.lu;
          output = 'L:\n${dec.l}\n\nU:\n${dec.u}';
        case 'QR':
          final dec = cur.qr;
          output = 'Q:\n${dec.q}\n\nR:\n${dec.r}';
      }
    } on MatrixError catch (e) {
      output = e.message;
    } catch (_) {
      output = 'Syntax ERROR';
    }
    setState(() {});
  }

  void _runVec(String op) {
    try {
      final A = _readVec(0);
      final B = _readVec(1);
      final cur = _readVec(_activeVec);
      switch (op) {
        case 'A+B':
          output = (A + B).toString();
        case 'A−B':
          output = (A - B).toString();
        case 'A·B':
          output = 'A·B = ${CalculatorEngine.formatNumber(A.dot(B), 10)}';
        case 'A×B':
          output = (A.cross(B)).toString();
        case '|V|':
          output = '|V| = ${CalculatorEngine.formatNumber(cur.norm, 10)}';
        case '∠(A,B)':
          final rad = A.angle(B);
          final deg = rad * 180 / 3.141592653589793;
          output = '${CalculatorEngine.formatNumber(deg, 8)}° (${CalculatorEngine.formatNumber(rad, 8)} rad)';
      }
    } on MatrixError catch (e) {
      output = e.message;
    } catch (_) {
      output = 'Syntax ERROR';
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    const matNames = ['MatA', 'MatB', 'MatC'];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Matrix & Vector'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Matrix'),
            Tab(text: 'Vector'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Row(
                children: [
                  SegmentedButton<int>(
                    segments: [
                      for (var i = 0; i < 3; i++)
                        ButtonSegment(value: i, label: Text(matNames[i])),
                    ],
                    selected: {_activeMat},
                    onSelectionChanged: (s) => setState(() => _activeMat = s.first),
                  ),
                  const Spacer(),
                  if (_matAns != null)
                    TextButton(
                      onPressed: () => _writeMat(_activeMat, _matAns!),
                      child: const Text('Load MatAns'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('Rows: '),
                  DropdownButton<int>(
                    key: const ValueKey('mat_rows'),
                    value: _rows[_activeMat],
                    items: [
                      for (var r = 1; r <= 4; r++)
                        DropdownMenuItem(value: r, child: Text('$r')),
                    ],
                    onChanged: (r) => setState(() => _rows[_activeMat] = r!),
                  ),
                  const SizedBox(width: 16),
                  const Text('Cols: '),
                  DropdownButton<int>(
                    key: const ValueKey('mat_cols'),
                    value: _cols[_activeMat],
                    items: [
                      for (var c = 1; c <= 4; c++)
                        DropdownMenuItem(value: c, child: Text('$c')),
                    ],
                    onChanged: (c) => setState(() => _cols[_activeMat] = c!),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).dividerColor),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < _rows[_activeMat]; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            for (var j = 0; j < _cols[_activeMat]; j++)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: TextField(
                                    key: ValueKey('mat_${_activeMat}_${i}_$j'),
                                    controller: _matCtrls[_activeMat][i][j],
                                    textAlign: TextAlign.center,
                                    keyboardType: const TextInputType.numberWithOptions(
                                        signed: true, decimal: true),
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      border: OutlineInputBorder(),
                                      contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final op in [
                    'A+B',
                    'A−B',
                    'A×B',
                    'det',
                    'inv',
                    'T',
                    'M²',
                    'M³',
                    'rref',
                    'Eigen',
                    'LU',
                    'QR',
                    'rank',
                  ])
                    OutlinedButton(
                      onPressed: () => _runMat(op),
                      child: Text(op),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SelectableText(
                output,
                key: const ValueKey('mat_output'),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 16),
              ),
            ],
          ),
          ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Row(
                children: [
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 0, label: Text('VecA')),
                      ButtonSegment(value: 1, label: Text('VecB')),
                    ],
                    selected: {_activeVec},
                    onSelectionChanged: (s) => setState(() => _activeVec = s.first),
                  ),
                  const Spacer(),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 2, label: Text('2D')),
                      ButtonSegment(value: 3, label: Text('3D')),
                    ],
                    selected: {_vecDims[_activeVec]},
                    onSelectionChanged: (s) =>
                        setState(() => _vecDims[_activeVec] = s.first),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (var i = 0; i < _vecDims[_activeVec]; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: TextField(
                          key: ValueKey('vec_${_activeVec}_$i'),
                          controller: _vecCtrls[_activeVec][i],
                          textAlign: TextAlign.center,
                          keyboardType: const TextInputType.numberWithOptions(
                              signed: true, decimal: true),
                          decoration: InputDecoration(
                            labelText: 'xyz'[i],
                            isDense: true,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final op in ['A+B', 'A−B', 'A·B', 'A×B', '|V|', '∠(A,B)'])
                    OutlinedButton(
                      onPressed: () => _runVec(op),
                      child: Text(op),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SelectableText(
                output,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 16),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
