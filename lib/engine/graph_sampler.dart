/// Pure-Dart sampling for cartesian, polar and parametric curves.
/// Returns polylines (breaks at discontinuities are represented by separate
/// segments) in math coordinates. The painter maps them to pixels.
library;

import 'dart:math' as math;
import 'ast.dart';
import 'evaluator.dart';
import 'parser.dart';

enum GraphKind { cartesian, polar, parametric }

class Pt {
  final double x, y;
  const Pt(this.x, this.y);
}

class GraphDef {
  GraphKind kind;
  String expr1; // y=f(x) | r=f(t) | x(t)
  String expr2; // only parametric: y(t)
  double tMin, tMax; // polar/parametric range (radians)
  bool visible;
  GraphDef(this.kind, this.expr1,
      {this.expr2 = '', this.tMin = 0, this.tMax = 2 * math.pi, this.visible = true});
}

class GraphViewport {
  double xMin, xMax, yMin, yMax;
  GraphViewport(this.xMin, this.xMax, this.yMin, this.yMax);
  GraphViewport copy() => GraphViewport(xMin, xMax, yMin, yMax);
  double get w => xMax - xMin;
  double get h => yMax - yMin;
}

List<List<Pt>> sampleGraph(GraphDef g, GraphViewport vp, {int samples = 800}) {
  final out = <List<Pt>>[];
  Node n1, n2;
  try {
    n1 = parseExpression(g.expr1);
    n2 = g.kind == GraphKind.parametric ? parseExpression(g.expr2) : n1;
  } on ParseException {
    return out;
  }
  final ctx = EvalContext(angle: AngleMode.rad);
  double? ev(Node n, String v, double t) {
    try {
      final r = evalReal(n, ctx.copyWith({v: t}));
      return r.isFinite ? r : null;
    } on EvalException {
      return null;
    }
  }

  var cur = <Pt>[];
  void flush() {
    if (cur.length > 1) out.add(cur);
    cur = <Pt>[];
  }

  switch (g.kind) {
    case GraphKind.cartesian:
      double? prev;
      for (var i = 0; i <= samples; i++) {
        final x = vp.xMin + vp.w * i / samples;
        final y = ev(n1, 'x', x);
        // break the line at undefined points and huge jumps (asymptotes)
        if (y == null || (prev != null && (y - prev).abs() > vp.h * 4)) {
          flush();
          prev = y;
          if (y == null) continue;
        }
        cur.add(Pt(x, y));
        prev = y;
      }
    case GraphKind.polar:
      final steps = samples * 2;
      for (var i = 0; i <= steps; i++) {
        final t = g.tMin + (g.tMax - g.tMin) * i / steps;
        final r = ev(n1, 't', t) ?? ev(n1, 'x', t); // allow "r=sin(3x)" too
        if (r == null) {
          flush();
          continue;
        }
        cur.add(Pt(r * math.cos(t), r * math.sin(t)));
      }
    case GraphKind.parametric:
      final steps = samples * 2;
      for (var i = 0; i <= steps; i++) {
        final t = g.tMin + (g.tMax - g.tMin) * i / steps;
        final x = ev(n1, 't', t), y = ev(n2, 't', t);
        if (x == null || y == null) {
          flush();
          continue;
        }
        cur.add(Pt(x, y));
      }
  }
  flush();
  return out;
}

/// Find y at x for trace mode.
double? evalAt(String expr, double x) {
  try {
    return evalReal(parseExpression(expr), EvalContext(angle: AngleMode.rad, vars: {'x': x}));
  } catch (_) {
    return null;
  }
}

/// TODO(graph): analysis tools - roots, extrema, intersections, area under
/// curve. Build them on solveNumeric / derivativeAt / integrateNumeric.
