import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../engine/calculator_engine.dart';
import '../engine/graph_analysis.dart';
import '../engine/graph_sampler.dart';
import 'tools/table_screen.dart';

/// Graph screen: list of curves (cartesian / polar / parametric), pan with one
/// finger, pinch to zoom, tap to trace, and graph analysis overlays.
class GraphScreen extends StatefulWidget {
  final List<GraphDef>? initialGraphs;
  const GraphScreen({super.key, this.initialGraphs});

  @override
  State<GraphScreen> createState() => _GraphScreenState();
}

class _GraphScreenState extends State<GraphScreen> {
  late final List<GraphDef> graphs;
  GraphViewport vp = GraphViewport(-10, 10, -6, 6);
  Offset? traceAt; // pixel position of the trace crosshair
  double? _tracedX;
  GraphViewport? _startVp;
  Offset? _startFocal;

  List<({Pt pt, String label, Color color})> analysisMarkers = [];
  TangentInfo? tangent;
  ({double integral, List<Pt> samples, double a, double b})? area;
  List<String> analysisSummary = [];

  static const lightColors = [
    Color(0xFF1565C0),
    Color(0xFFC62828),
    Color(0xFF2E7D32),
    Color(0xFF6A1B9A),
    Color(0xFFEF6C00),
  ];
  static const darkColors = [
    Color(0xFF64B5F6),
    Color(0xFFEF5350),
    Color(0xFF81C784),
    Color(0xFFBA68C8),
    Color(0xFFFFB74D),
  ];

  @override
  void initState() {
    super.initState();
    graphs = widget.initialGraphs != null && widget.initialGraphs!.isNotEmpty
        ? widget.initialGraphs!
        : [GraphDef(GraphKind.cartesian, 'sin(x)')];
  }

  List<Color> _palette(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkColors : lightColors;

  GraphDef? get _primaryCartesian {
    for (final g in graphs) {
      if (g.visible && g.kind == GraphKind.cartesian) return g;
    }
    return null;
  }

  void _clearAnalysis() {
    setState(() {
      analysisMarkers = [];
      tangent = null;
      area = null;
      analysisSummary = [];
    });
  }

  String _fmtPt(Pt p) =>
      '(${CalculatorEngine.formatNumber(p.x, 5)}, ${CalculatorEngine.formatNumber(p.y, 5)})';

  void _analyzeRoots() {
    final g = _primaryCartesian;
    if (g == null) return;
    final roots = findGraphRoots(g.expr1, vp.xMin, vp.xMax);
    setState(() {
      tangent = null;
      area = null;
      analysisMarkers = [
        for (final r in roots) (pt: r, label: 'R', color: Colors.teal),
      ];
      analysisSummary = roots.isEmpty
          ? ['No roots in view']
          : [for (final r in roots) 'Root ${_fmtPt(r)}'];
    });
  }

  void _analyzeExtrema() {
    final g = _primaryCartesian;
    if (g == null) return;
    final ex = findGraphExtrema(g.expr1, vp.xMin, vp.xMax);
    setState(() {
      tangent = null;
      area = null;
      analysisMarkers = [
        for (final e in ex)
          (
            pt: Pt(e.x, e.y),
            label: e.isMax ? 'Max' : 'Min',
            color: e.isMax ? Colors.deepOrange : Colors.indigo,
          ),
      ];
      analysisSummary = ex.isEmpty
          ? ['No extrema in view']
          : [
              for (final e in ex)
                '${e.isMax ? 'Max' : 'Min'} ${_fmtPt(Pt(e.x, e.y))}',
            ];
    });
  }

  void _analyzeIntersect() {
    final cart = graphs.where((g) => g.visible && g.kind == GraphKind.cartesian).toList();
    if (cart.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least 2 visible y=f(x) curves')),
      );
      return;
    }
    final pts = findGraphIntersections(cart[0].expr1, cart[1].expr1, vp.xMin, vp.xMax);
    setState(() {
      tangent = null;
      area = null;
      analysisMarkers = [
        for (final p in pts) (pt: p, label: 'Int', color: Colors.purple),
      ];
      analysisSummary = pts.isEmpty
          ? ['No intersections in view']
          : [for (final p in pts) 'Intersect ${_fmtPt(p)}'];
    });
  }

  Future<void> _analyzeTangent() async {
    final g = _primaryCartesian;
    if (g == null) return;
    final defaultX = _tracedX != null
        ? CalculatorEngine.formatNumber(_tracedX!, 6)
        : '0';
    final ctrl = TextEditingController(text: defaultX);
    final val = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tangent at x₀'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
          decoration: const InputDecoration(labelText: 'x₀'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, double.tryParse(ctrl.text.trim())),
            child: const Text('Plot'),
          ),
        ],
      ),
    );
    if (val == null) return;
    final info = computeTangentLine(g.expr1, val);
    setState(() {
      area = null;
      tangent = info;
      if (info == null) {
        analysisMarkers = [];
        analysisSummary = ['Tangent undefined at x=$val'];
      } else {
        analysisMarkers = [
          (pt: Pt(info.x0, info.y0), label: 'T', color: Colors.amber.shade800),
        ];
        analysisSummary = [
          info.equation,
          'dy/dx = ${CalculatorEngine.formatNumber(info.slope, 6)}',
        ];
      }
    });
  }

  Future<void> _analyzeArea() async {
    final g = _primaryCartesian;
    if (g == null) return;
    final aCtrl = TextEditingController(text: '0');
    final bCtrl = TextEditingController(text: '3.14159265');
    final bounds = await showDialog<(double, double)>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Definite Area ∫ f(x) dx'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: aCtrl,
              keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
              decoration: const InputDecoration(labelText: 'Lower bound a'),
            ),
            TextField(
              controller: bCtrl,
              keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
              decoration: const InputDecoration(labelText: 'Upper bound b'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final a = double.tryParse(aCtrl.text.trim());
              final b = double.tryParse(bCtrl.text.trim());
              if (a != null && b != null) Navigator.pop(ctx, (a, b));
            },
            child: const Text('Compute'),
          ),
        ],
      ),
    );
    if (bounds == null) return;
    final res = computeGraphArea(g.expr1, bounds.$1, bounds.$2);
    setState(() {
      tangent = null;
      analysisMarkers = [];
      if (res == null) {
        area = null;
        analysisSummary = ['Area undefined on interval'];
      } else {
        area = (integral: res.integral, samples: res.samples, a: bounds.$1, b: bounds.$2);
        analysisSummary = [
          '∫[${CalculatorEngine.formatNumber(bounds.$1, 4)}, ${CalculatorEngine.formatNumber(bounds.$2, 4)}] = ${CalculatorEngine.formatNumber(res.integral, 8)}',
        ];
      }
    });
  }

  void _edit(int i) async {
    final g = graphs[i];
    final c1 = TextEditingController(text: g.expr1);
    final c2 = TextEditingController(text: g.expr2);
    var kind = g.kind;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text('Curve ${i + 1}'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            SegmentedButton<GraphKind>(
              segments: const [
                ButtonSegment(value: GraphKind.cartesian, label: Text('y=f(x)')),
                ButtonSegment(value: GraphKind.polar, label: Text('r=f(t)')),
                ButtonSegment(value: GraphKind.parametric, label: Text('x(t),y(t)')),
              ],
              selected: {kind},
              onSelectionChanged: (s) => setD(() => kind = s.first),
            ),
            TextField(
                controller: c1,
                decoration: InputDecoration(
                    labelText: switch (kind) {
                  GraphKind.cartesian => 'y =',
                  GraphKind.polar => 'r =',
                  GraphKind.parametric => 'x(t) =',
                })),
            if (kind == GraphKind.parametric)
              TextField(controller: c2, decoration: const InputDecoration(labelText: 'y(t) =')),
          ]),
          actions: [
            TextButton(
                onPressed: () {
                  setState(() => graphs.removeAt(i));
                  Navigator.pop(ctx);
                },
                child: const Text('Delete')),
            FilledButton(
                onPressed: () {
                  setState(() {
                    g.kind = kind;
                    g.expr1 = c1.text;
                    g.expr2 = c2.text;
                  });
                  Navigator.pop(ctx);
                },
                child: const Text('OK')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Graph'), actions: [
        IconButton(
            tooltip: 'Table',
            icon: const Icon(Icons.table_chart),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const TableScreen()))),
        IconButton(
            tooltip: 'Add curve',
            icon: const Icon(Icons.add),
            onPressed: () {
              setState(() => graphs.add(GraphDef(GraphKind.cartesian, 'x')));
              _edit(graphs.length - 1);
            }),
        IconButton(
            tooltip: 'Reset view',
            icon: const Icon(Icons.center_focus_strong),
            onPressed: () => setState(() {
                  vp = GraphViewport(-10, 10, -6, 6);
                  traceAt = null;
                  _tracedX = null;
                })),
      ]),
      body: Column(children: [
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (var i = 0; i < graphs.length; i++)
              Padding(
                padding: const EdgeInsets.all(4),
                child: InputChip(
                  avatar: CircleAvatar(backgroundColor: palette[i % palette.length], radius: 6),
                  label: Text(graphs[i].kind == GraphKind.parametric
                      ? '(${graphs[i].expr1}, ${graphs[i].expr2})'
                      : graphs[i].expr1),
                  onPressed: () => _edit(i),
                ),
              ),
          ]),
        ),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            children: [
              ActionChip(label: const Text('Roots'), onPressed: _analyzeRoots),
              const SizedBox(width: 6),
              ActionChip(label: const Text('Min/Max'), onPressed: _analyzeExtrema),
              const SizedBox(width: 6),
              ActionChip(label: const Text('Intersect'), onPressed: _analyzeIntersect),
              const SizedBox(width: 6),
              ActionChip(label: const Text('Tangent'), onPressed: _analyzeTangent),
              const SizedBox(width: 6),
              ActionChip(label: const Text('Area ∫dx'), onPressed: _analyzeArea),
              if (analysisSummary.isNotEmpty) ...[
                const SizedBox(width: 6),
                ActionChip(label: const Text('Clear'), onPressed: _clearAnalysis),
              ],
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(builder: (ctx, box) {
            final size = Size(box.maxWidth, box.maxHeight);
            return GestureDetector(
              onScaleStart: (d) {
                _startVp = vp.copy();
                _startFocal = d.localFocalPoint;
              },
              onScaleUpdate: (d) {
                final s = _startVp!;
                // pan
                final dx = (d.localFocalPoint.dx - _startFocal!.dx) / size.width * s.w;
                final dy = (d.localFocalPoint.dy - _startFocal!.dy) / size.height * s.h;
                // zoom about the focal point
                final k = 1 / d.scale.clamp(0.05, 20);
                final fx = s.xMin + _startFocal!.dx / size.width * s.w;
                final fy = s.yMax - _startFocal!.dy / size.height * s.h;
                setState(() {
                  vp = GraphViewport(
                    fx - (fx - s.xMin) * k - dx,
                    fx + (s.xMax - fx) * k - dx,
                    fy - (fy - s.yMin) * k + dy,
                    fy + (s.yMax - fy) * k + dy,
                  );
                  traceAt = null;
                  _tracedX = null;
                });
              },
              onTapDown: (d) => setState(() {
                traceAt = d.localPosition;
                _tracedX = vp.xMin + d.localPosition.dx / size.width * vp.w;
              }),
              child: CustomPaint(
                size: size,
                painter: GraphPainter(
                  graphs,
                  vp,
                  traceAt,
                  Theme.of(context).colorScheme.onSurface,
                  palette: palette,
                  markers: analysisMarkers,
                  tangent: tangent,
                  areaSamples: area?.samples,
                ),
              ),
            );
          }),
        ),
        if (analysisSummary.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final s in analysisSummary)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(s, style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
                    ),
                ],
              ),
            ),
          ),
      ]),
    );
  }
}

class GraphPainter extends CustomPainter {
  final List<GraphDef> graphs;
  final GraphViewport vp;
  final Offset? trace;
  final Color fg;
  final List<Color> palette;
  final List<({Pt pt, String label, Color color})> markers;
  final TangentInfo? tangent;
  final List<Pt>? areaSamples;
  final List<Pt> scatterPoints;

  GraphPainter(
    this.graphs,
    this.vp,
    this.trace,
    this.fg, {
    this.palette = _GraphScreenState.lightColors,
    this.markers = const [],
    this.tangent,
    this.areaSamples,
    this.scatterPoints = const [],
  });

  Offset _px(double x, double y, Size s) =>
      Offset((x - vp.xMin) / vp.w * s.width, (vp.yMax - y) / vp.h * s.height);

  double _niceStep(double span) {
    final raw = span / 8;
    final p = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    final f = raw / p;
    return (f < 2 ? 1 : f < 5 ? 2 : 5) * p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = fg.withValues(alpha: 0.12);
    final axis = Paint()
      ..color = fg.withValues(alpha: 0.7)
      ..strokeWidth = 1.5;
    final sx = _niceStep(vp.w), sy = _niceStep(vp.h);
    final tp = TextPainter(textDirection: TextDirection.ltr);
    void label(String t, Offset o, [Color? color]) {
      tp.text = TextSpan(
        text: t,
        style: TextStyle(color: color ?? fg.withValues(alpha: 0.6), fontSize: 10),
      );
      tp.layout();
      tp.paint(canvas, o);
    }

    for (var x = (vp.xMin / sx).ceil() * sx; x <= vp.xMax; x += sx) {
      canvas.drawLine(_px(x, vp.yMin, size), _px(x, vp.yMax, size), grid);
      label(x.toStringAsFixed(sx < 1 ? 1 : 0), _px(x, 0, size) + const Offset(2, 2));
    }
    for (var y = (vp.yMin / sy).ceil() * sy; y <= vp.yMax; y += sy) {
      canvas.drawLine(_px(vp.xMin, y, size), _px(vp.xMax, y, size), grid);
      label(y.toStringAsFixed(sy < 1 ? 1 : 0), _px(0, y, size) + const Offset(2, 2));
    }
    canvas.drawLine(_px(vp.xMin, 0, size), _px(vp.xMax, 0, size), axis);
    canvas.drawLine(_px(0, vp.yMin, size), _px(0, vp.yMax, size), axis);

    // Area shading under curve
    if (areaSamples != null && areaSamples!.length > 1) {
      final path = Path();
      final first = _px(areaSamples!.first.x, 0, size);
      path.moveTo(first.dx, first.dy);
      for (final p in areaSamples!) {
        final o = _px(p.x, p.y, size);
        path.lineTo(o.dx, o.dy);
      }
      final last = _px(areaSamples!.last.x, 0, size);
      path.lineTo(last.dx, last.dy);
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..color = palette.first.withValues(alpha: 0.22)
          ..style = PaintingStyle.fill,
      );
    }

    for (var i = 0; i < graphs.length; i++) {
      final g = graphs[i];
      if (!g.visible) continue;
      final paint = Paint()
        ..color = palette[i % palette.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round;
      for (final seg in sampleGraph(g, vp)) {
        final path = Path();
        for (var k = 0; k < seg.length; k++) {
          final o = _px(seg[k].x, seg[k].y, size);
          k == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
        }
        canvas.drawPath(path, paint);
      }
      // Trace readout for cartesian curves.
      if (trace != null && g.kind == GraphKind.cartesian) {
        final x = vp.xMin + trace!.dx / size.width * vp.w;
        final y = evalAt(g.expr1, x);
        if (y != null && y.isFinite) {
          final o = _px(x, y, size);
          canvas.drawCircle(o, 5, Paint()..color = paint.color);
          label('(${x.toStringAsFixed(3)}, ${y.toStringAsFixed(3)})', o + const Offset(8, -14));
        }
      }
    }

    // Tangent line
    if (tangent != null) {
      final y1 = tangent!.slope * vp.xMin + tangent!.intercept;
      final y2 = tangent!.slope * vp.xMax + tangent!.intercept;
      canvas.drawLine(
        _px(vp.xMin, y1, size),
        _px(vp.xMax, y2, size),
        Paint()
          ..color = Colors.amber.shade800
          ..strokeWidth = 1.8,
      );
    }

    // Scatter points (for STAT regression plot)
    if (scatterPoints.isNotEmpty) {
      final ptPaint = Paint()..color = palette[1 % palette.length];
      for (final p in scatterPoints) {
        canvas.drawCircle(_px(p.x, p.y, size), 4.2, ptPaint);
      }
    }

    // Analysis markers (roots, extrema, intersections, tangent point)
    for (final m in markers) {
      final o = _px(m.pt.x, m.pt.y, size);
      canvas.drawCircle(o, 5, Paint()..color = m.color);
      canvas.drawCircle(
        o,
        5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      label(
        '${m.label}(${m.pt.x.toStringAsFixed(2)},${m.pt.y.toStringAsFixed(2)})',
        o + const Offset(6, -14),
        m.color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant GraphPainter old) => true;
}
