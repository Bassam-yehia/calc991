/// Pure-Dart graph analysis (roots, local extrema, intersections, tangent line,
/// definite area) and function table generation (TABLE mode).
library;

import 'dart:math' as math;

import 'ast.dart';
import 'calculator_engine.dart';
import 'evaluator.dart';
import 'graph_sampler.dart';
import 'numeric.dart';
import 'parser.dart';
import 'solver.dart';
import 'symbolic.dart';

class GraphExtremum {
  final double x, y;
  final bool isMax;
  const GraphExtremum(this.x, this.y, {required this.isMax});
}

class TangentInfo {
  final double x0, y0, slope, intercept;
  final String equation;
  const TangentInfo({
    required this.x0,
    required this.y0,
    required this.slope,
    required this.intercept,
    required this.equation,
  });
}

class TableRowEntry {
  final double x;
  final double? fx;
  final double? gx;
  const TableRowEntry(this.x, this.fx, [this.gx]);
}

double? _evalRad(Node n, double x) {
  try {
    final y = evalReal(n, EvalContext(angle: AngleMode.rad, vars: {'x': x}));
    return y.isFinite ? y : null;
  } on EvalException {
    return null;
  }
}

/// Find real roots of [expr] in [xMin, xMax] (sign changes + tangent-touch roots).
List<Pt> findGraphRoots(String expr, double xMin, double xMax) {
  if (xMax <= xMin) return const [];
  final Node node;
  try {
    node = parseExpression(expr);
  } catch (_) {
    return const [];
  }
  final ctx = EvalContext(angle: AngleMode.rad);
  final raw = solveNumeric(node, 'x', ctx, lo: xMin, hi: xMax, samples: 1200);
  final out = <double>[...raw];

  // Also detect even-multiplicity roots where f touches zero at an extremum.
  for (final ex in findGraphExtrema(expr, xMin, xMax)) {
    if (ex.y.abs() < 1e-6) {
      if (!out.any((r) => (r - ex.x).abs() < 1e-5 * math.max(1.0, ex.x.abs()))) {
        out.add(ex.x);
      }
    }
  }
  out.sort();
  return [for (final x in out) Pt(x, 0)];
}

/// Find local maxima and minima of [expr] in [xMin, xMax].
List<GraphExtremum> findGraphExtrema(
  String expr,
  double xMin,
  double xMax, {
  int samples = 600,
}) {
  if (xMax <= xMin) return const [];
  final Node node;
  try {
    node = parseExpression(expr);
  } catch (_) {
    return const [];
  }
  final ctx = EvalContext(angle: AngleMode.rad);
  double? deriv(double x) {
    try {
      final y = _evalRad(node, x);
      if (y == null) return null;
      final d = derivativeAt(node, 'x', x, ctx);
      return d.isFinite ? d : null;
    } on EvalException {
      return null;
    }
  }

  final res = <GraphExtremum>[];
  void addIfDistinct(GraphExtremum e) {
    if (!res.any((p) => (p.x - e.x).abs() < 1e-5 * math.max(1.0, e.x.abs()))) {
      res.add(e);
    }
  }

  var prevX = xMin;
  var prevD = deriv(prevX);
  var prevY = _evalRad(node, prevX);
  final span = xMax - xMin;
  final hCurv = math.max(1e-4, span * 1e-4);

  for (var i = 1; i <= samples; i++) {
    final x = xMin + span * i / samples;
    final d = deriv(x);
    final y = _evalRad(node, x);
    if (prevD != null &&
        d != null &&
        prevY != null &&
        y != null &&
        (y - prevY).abs() < span * 20) {
      if (prevD.abs() < 1e-10) {
        _classifyAndAdd(node, prevX, hCurv, addIfDistinct);
      } else if (prevD * d < 0) {
        var a = prevX, b = x, da = prevD;
        for (var it = 0; it < 45; it++) {
          final m = (a + b) / 2;
          final dm = deriv(m);
          if (dm == null) {
            a = b = double.nan;
            break;
          }
          if (dm == 0 || (b - a).abs() < 1e-12) {
            a = b = m;
            break;
          }
          if (da * dm < 0) {
            b = m;
          } else {
            a = m;
            da = dm;
          }
        }
        if (!a.isNaN) {
          _classifyAndAdd(node, (a + b) / 2, hCurv, addIfDistinct);
        }
      }
    }
    prevX = x;
    prevD = d;
    prevY = y;
  }
  res.sort((a, b) => a.x.compareTo(b.x));
  return res;
}

void _classifyAndAdd(
  Node node,
  double xc,
  double h,
  void Function(GraphExtremum) add,
) {
  final yc = _evalRad(node, xc);
  final yl = _evalRad(node, xc - h);
  final yr = _evalRad(node, xc + h);
  if (yc == null || yl == null || yr == null) return;
  if (yc > yl + 1e-10 && yc > yr + 1e-10) {
    add(GraphExtremum(xc, yc, isMax: true));
  } else if (yc < yl - 1e-10 && yc < yr - 1e-10) {
    add(GraphExtremum(xc, yc, isMax: false));
  }
}

/// Find intersections between cartesian [expr1] and [expr2] in [xMin, xMax].
List<Pt> findGraphIntersections(
  String expr1,
  String expr2,
  double xMin,
  double xMax,
) {
  if (xMax <= xMin) return const [];
  final Node n1, n2;
  try {
    n1 = parseExpression(expr1);
    n2 = parseExpression(expr2);
  } catch (_) {
    return const [];
  }
  final roots = findGraphRoots('($expr1)-($expr2)', xMin, xMax);
  final out = <Pt>[];
  for (final r in roots) {
    final y1 = _evalRad(n1, r.x);
    final y2 = _evalRad(n2, r.x);
    if (y1 != null && y2 != null && (y1 - y2).abs() < 1e-4 * math.max(1.0, y1.abs())) {
      out.add(Pt(r.x, (y1 + y2) / 2));
    }
  }
  return out;
}

/// Compute tangent line to [expr] at x = [x0].
TangentInfo? computeTangentLine(
  String expr,
  double x0, {
  SymbolicBackend? symbolic,
}) {
  final Node node;
  try {
    node = parseExpression(expr);
  } catch (_) {
    return null;
  }
  final y0 = _evalRad(node, x0);
  if (y0 == null) return null;

  final ctx = EvalContext(angle: AngleMode.rad);
  double? slope;
  if (symbolic != null) {
    try {
      final dNode = symbolic.derivative(node, 'x');
      if (dNode != null) {
        final v = evalReal(dNode, ctx.copyWith({'x': x0}));
        if (v.isFinite) slope = v;
      }
    } catch (_) {}
  }
  try {
    slope ??= derivativeAt(node, 'x', x0, ctx);
  } on EvalException {
    return null;
  }
  if (!slope.isFinite) return null;

  final intercept = y0 - slope * x0;
  final mStr = CalculatorEngine.formatNumber(slope, 6);
  final bAbs = CalculatorEngine.formatNumber(intercept.abs(), 6);
  final eq = intercept.abs() < 1e-12
      ? 'y = ${mStr}x'
      : 'y = ${mStr}x ${intercept >= 0 ? '+' : '-'} $bAbs';
  return TangentInfo(
    x0: x0,
    y0: y0,
    slope: slope,
    intercept: intercept,
    equation: eq,
  );
}

/// Compute definite integral area and curve samples on [a, b].
({double integral, List<Pt> samples})? computeGraphArea(
  String expr,
  double a,
  double b,
) {
  final Node node;
  try {
    node = parseExpression(expr);
  } catch (_) {
    return null;
  }
  final ctx = EvalContext(angle: AngleMode.rad);
  final val = integrateNumeric(node, 'x', a, b, ctx);
  if (!val.isFinite) return null;
  final lo = math.min(a, b);
  final hi = math.max(a, b);
  const steps = 160;
  final pts = <Pt>[];
  for (var i = 0; i <= steps; i++) {
    final x = lo + (hi - lo) * i / steps;
    final y = _evalRad(node, x);
    if (y != null) pts.add(Pt(x, y));
  }
  return (integral: val, samples: pts);
}

/// Generate a function value table for TABLE mode.
List<TableRowEntry> generateFunctionTable(
  String fExpr, {
  String? gExpr,
  required double start,
  required double end,
  required double step,
  AngleMode angle = AngleMode.rad,
}) {
  if (!start.isFinite || !end.isFinite || !step.isFinite || step <= 0 || end < start) {
    throw CalcError('Range ERROR');
  }
  final count = ((end - start) / step).floor() + 1;
  if (count > 1000) {
    throw CalcError('Table exceeds 1000 rows');
  }
  final Node fNode;
  Node? gNode;
  try {
    fNode = parseExpression(fExpr);
    if (gExpr != null && gExpr.trim().isNotEmpty) {
      gNode = parseExpression(gExpr);
    }
  } on ParseException catch (e) {
    throw CalcError(e.toString());
  }

  final ctx = EvalContext(angle: angle);
  double? evalOpt(Node n, double x) {
    try {
      final y = evalReal(n, ctx.copyWith({'x': x}));
      return y.isFinite ? y : null;
    } on EvalException {
      return null;
    }
  }

  final rows = <TableRowEntry>[];
  for (var i = 0; i < count; i++) {
    var x = start + i * step;
    if (x.abs() < 1e-12) x = 0.0;
    if (x > end + step * 1e-6) break;
    rows.add(TableRowEntry(x, evalOpt(fNode, x), gNode == null ? null : evalOpt(gNode, x)));
  }
  return rows;
}
