/// Equation solvers: polynomial roots (deg 2..5+), linear systems, general SOLVE.
library;

import 'dart:math' as math;
import 'ast.dart';
import 'complex.dart';
import 'evaluator.dart';

/// Roots of a polynomial given coefficients [c] highest degree first,
/// via Durand-Kerner iteration. Handles real and complex roots.
List<Complex> polyRoots(List<double> c) {
  while (c.isNotEmpty && c.first == 0) {
    c = c.sublist(1);
  }
  final n = c.length - 1;
  if (n < 1) return [];
  if (n == 1) return [Complex(-c[1] / c[0])];
  final a = c.map((x) => x / c[0]).toList();
  if (n == 2) {
    final d = a[1] * a[1] - 4 * a[2];
    final sq = Complex(d).sqrt();
    final q = [(Complex(-a[1]) + sq) / const Complex(2), (Complex(-a[1]) - sq) / const Complex(2)];
    q.sort((x, y) => x.re != y.re ? x.re.compareTo(y.re) : x.im.compareTo(y.im));
    return q;
  }
  var roots = List.generate(n, (k) => const Complex(0.4, 0.9).pow(Complex(k.toDouble())));
  Complex eval(Complex z) {
    var r = const Complex(1);
    for (var i = 1; i <= n; i++) {
      r = r * z + Complex(a[i]);
    }
    return r;
  }

  for (var it = 0; it < 500; it++) {
    var delta = 0.0;
    final next = [...roots];
    for (var i = 0; i < n; i++) {
      var den = const Complex(1);
      for (var j = 0; j < n; j++) {
        if (j != i) den = den * (next[i] - next[j]);
      }
      final step = eval(next[i]) / den;
      next[i] = next[i] - step;
      delta = math.max(delta, step.abs);
    }
    roots = next;
    if (delta < 1e-14) break;
  }
  // Clean tiny parts.
  return roots
      .map((z) => Complex(z.re.abs() < 1e-10 ? 0 : z.re, z.im.abs() < 1e-10 ? 0 : z.im))
      .toList()
    ..sort((x, y) => x.re != y.re ? x.re.compareTo(y.re) : x.im.compareTo(y.im));
}

/// Solve A x = b by Gaussian elimination with partial pivoting.
/// Returns null if the system is singular.
List<double>? solveLinear(List<List<double>> A, List<double> b) {
  final n = b.length;
  final m = [for (var i = 0; i < n; i++) [...A[i], b[i]]];
  for (var col = 0; col < n; col++) {
    var piv = col;
    for (var r = col + 1; r < n; r++) {
      if (m[r][col].abs() > m[piv][col].abs()) piv = r;
    }
    if (m[piv][col].abs() < 1e-12) return null;
    final t = m[col];
    m[col] = m[piv];
    m[piv] = t;
    for (var r = 0; r < n; r++) {
      if (r == col) continue;
      final f = m[r][col] / m[col][col];
      for (var k = col; k <= n; k++) {
        m[r][k] -= f * m[col][k];
      }
    }
  }
  return [for (var i = 0; i < n; i++) m[i][n] / m[i][i]];
}

/// General SOLVE for f(x) = 0 (use "lhs-(rhs)" for equations).
/// Scans [lo, hi] for sign changes, refines with bisection+Newton polish.
/// [guess] mimics Casio's SOLVE start value: if given, Newton from there first.
List<double> solveNumeric(Node f, String v, EvalContext c,
    {double lo = -100, double hi = 100, double? guess, int samples = 4000}) {
  double g(double x) {
    try {
      return evalReal(f, c.copyWith({v: x}));
    } on EvalException {
      return double.nan;
    }
  }

  final roots = <double>[];
  void add(double r) {
    if (!roots.any((x) => (x - r).abs() < 1e-7 * math.max(1, r.abs()))) roots.add(r);
  }

  if (guess != null) {
    var x = guess;
    for (var i = 0; i < 100; i++) {
      final h = 1e-6 * math.max(1, x.abs());
      final d = (g(x + h) - g(x - h)) / (2 * h);
      if (d == 0 || d.isNaN) break;
      final nx = x - g(x) / d;
      if ((nx - x).abs() < 1e-14) {
        x = nx;
        break;
      }
      x = nx;
    }
    if (g(x).abs() < 1e-8) add(x);
    if (roots.isNotEmpty) return roots;
  }
  var prevX = lo, prevY = g(lo);
  for (var i = 1; i <= samples; i++) {
    final x = lo + (hi - lo) * i / samples;
    final y = g(x);
    if (!prevY.isNaN && !y.isNaN) {
      if (prevY == 0) {
        add(prevX);
      } else if (prevY * y < 0) {
        var a = prevX, b = x, fa = prevY;
        for (var k = 0; k < 200; k++) {
          final m = (a + b) / 2, fm = g(m);
          if (fm == 0 || (b - a).abs() < 1e-15) {
            a = b = m;
            break;
          }
          if (fa * fm < 0) {
            b = m;
          } else {
            a = m;
            fa = fm;
          }
        }
        final r = (a + b) / 2;
        // reject poles (sign change through infinity)
        if (g(r).abs() < 1e-6 || g(r).abs() < prevY.abs()) add(r);
      }
    }
    prevX = x;
    prevY = y;
  }
  if (g(prevX) == 0) add(prevX);
  roots.sort();
  return roots;
}

/// Extract polynomial coefficients (highest first) from [n] in [v], or null.
List<double>? polyCoefficients(Node n, String v) {
  final c = _coeffs(n, v);
  if (c == null) return null;
  var deg = c.length - 1;
  while (deg > 0 && c[deg] == 0) {
    deg--;
  }
  return c.sublist(0, deg + 1).reversed.toList();
}

// low->high
List<double>? _coeffs(Node n, String v) {
  switch (n) {
    case Num(value: final x):
      return [x];
    case Const() || Var():
      if (n is Var && n.name == v) return [0, 1];
      if (n is Var) return null;
      try {
        return [evalReal(n, EvalContext())];
      } on EvalException {
        return null;
      }
    case Neg(arg: final a):
      final c = _coeffs(a, v);
      return c?.map((x) => -x).toList();
    case Bin(op: final o, left: final l, right: final r):
      final a = _coeffs(l, v), b = _coeffs(r, v);
      if (a == null || b == null) return null;
      switch (o) {
        case '+' || '-':
          final k = math.max(a.length, b.length);
          return [for (var i = 0; i < k; i++) (i < a.length ? a[i] : 0) + (o == '+' ? 1 : -1) * (i < b.length ? b[i] : 0)];
        case '*':
          final out = List<double>.filled(a.length + b.length - 1, 0);
          for (var i = 0; i < a.length; i++) {
            for (var j = 0; j < b.length; j++) {
              out[i + j] += a[i] * b[j];
            }
          }
          return out;
        case '/':
          if (b.length != 1 || b[0] == 0) return null;
          return a.map((x) => x / b[0]).toList();
        case '^':
          if (b.length != 1 || b[0] < 0 || b[0] != b[0].roundToDouble()) return null;
          var res = [1.0];
          for (var k = 0; k < b[0]; k++) {
            final out = List<double>.filled(res.length + a.length - 1, 0);
            for (var i = 0; i < res.length; i++) {
              for (var j = 0; j < a.length; j++) {
                out[i + j] += res[i] * a[j];
              }
            }
            res = out;
          }
          return res;
      }
      return null;
    default:
      return null;
  }
}
