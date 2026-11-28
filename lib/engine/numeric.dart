/// Numeric calculus: integral, derivative at a point, limits, sums, products.
library;

import 'dart:math' as math;
import 'ast.dart';
import 'evaluator.dart';

double _f(Node f, String v, double x, EvalContext c) =>
    evalReal(f, c.copyWith({v: x}));

/// Adaptive Gauss-Kronrod-free Simpson with Richardson refinement.
double integrateNumeric(Node f, String v, double a, double b, EvalContext c,
    {double tol = 1e-10}) {
  if (a == b) return 0;
  if (a > b) return -integrateNumeric(f, v, b, a, c, tol: tol);
  double g(double x) => _f(f, v, x, c);
  // Avoid endpoint singularities by nudging inward.
  double ga(double x) {
    try {
      final y = g(x);
      return y.isFinite ? y : 0;
    } on EvalException {
      return g(x + (b - a) * 1e-12);
    }
  }

  double simpson(double fa, double fm, double fb, double h) => h / 6 * (fa + 4 * fm + fb);
  double rec(double lo, double hi, double fa, double fm, double fb, double whole,
      double eps, int depth) {
    final m = (lo + hi) / 2;
    final lm = (lo + m) / 2, rm = (m + hi) / 2;
    final flm = ga(lm), frm = ga(rm);
    final left = simpson(fa, flm, fm, m - lo);
    final right = simpson(fm, frm, fb, hi - m);
    if (depth <= 0 || (left + right - whole).abs() <= 15 * eps) {
      return left + right + (left + right - whole) / 15;
    }
    return rec(lo, m, fa, flm, fm, left, eps / 2, depth - 1) +
        rec(m, hi, fm, frm, fb, right, eps / 2, depth - 1);
  }

  final fa = ga(a), fb = ga(b), fm = ga((a + b) / 2);
  return rec(a, b, fa, fm, fb, simpson(fa, fm, fb, b - a), tol, 40);
}

/// Derivative at a point via 5-point stencil with Richardson step control.
double derivativeAt(Node f, String v, double x, EvalContext c) {
  double best = double.nan, bestErr = double.infinity;
  var h = 0.01 * math.max(1.0, x.abs());
  double prev = double.nan;
  for (var i = 0; i < 8; i++) {
    final d = (-_f(f, v, x + 2 * h, c) + 8 * _f(f, v, x + h, c) - 8 * _f(f, v, x - h, c) + _f(f, v, x - 2 * h, c)) / (12 * h);
    if (!prev.isNaN) {
      final err = (d - prev).abs();
      if (err < bestErr) {
        bestErr = err;
        best = d;
      }
    } else {
      best = d;
    }
    prev = d;
    h /= 4;
  }
  return best;
}

/// Numeric limit. [dir]: 0 two-sided, +1 from right, -1 from left.
/// [at] may be infinite. Returns NaN if the sides disagree / diverge.
double limitNumeric(Node f, String v, double at, EvalContext c, {int dir = 0}) {
  double side(int s) {
    final seq = <double>[];
    for (var k = 3; k <= 12; k++) {
      if (at.isInfinite && k > 8) break;
      final x = at.isInfinite ? at.sign * math.pow(10, k).toDouble() : at + s * math.pow(10, -k).toDouble();
      try {
        seq.add(_f(f, v, x, c));
      } on EvalException {
        // skip undefined points
      }
    }
    if (seq.length < 4) return double.nan;
    final tail = seq.sublist(seq.length - 3);
    if (tail.any((t) => t.isInfinite)) return tail.last;
    final tolr = 1e-5 * math.max(1.0, tail.last.abs());
    if ((tail[2] - tail[1]).abs() < tolr) return tail[2];
    if (tail[2].abs() > tail[1].abs() * 5 && tail[2].abs() > 1e6) {
      return tail[2] > 0 ? double.infinity : double.negativeInfinity;
    }
    return double.nan;
  }

  if (at.isInfinite) return side(0);
  if (dir != 0) return side(dir);
  final l = side(-1), r = side(1);
  if (l.isNaN || r.isNaN) return double.nan;
  if ((l - r).abs() <= 1e-6 * math.max(1.0, l.abs())) return (l + r) / 2;
  return double.nan;
}

double sumSeries(Node f, String v, int from, int to, EvalContext c) {
  var s = 0.0;
  for (var k = from; k <= to; k++) {
    s += _f(f, v, k.toDouble(), c);
  }
  return s;
}

double prodSeries(Node f, String v, int from, int to, EvalContext c) {
  var s = 1.0;
  for (var k = from; k <= to; k++) {
    s *= _f(f, v, k.toDouble(), c);
  }
  return s;
}
