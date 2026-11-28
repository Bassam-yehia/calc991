/// STAT & DIST mode: one-variable stats, 6 regressions, and 15-digit
/// normal/binomial/Poisson probability distributions backed by `package:data`.
library;

import 'dart:math' as math;

import 'package:data/stats.dart' as ds;

import 'solver.dart';

class OneVar {
  final int n;
  final double mean, sum, sumSq, popStd, sampleStd, min, max, median, q1, q3;
  OneVar._(this.n, this.mean, this.sum, this.sumSq, this.popStd, this.sampleStd,
      this.min, this.max, this.median, this.q1, this.q3);

  factory OneVar(List<double> x, {List<double>? freq}) {
    if (x.isEmpty) throw ArgumentError('Empty data');
    final data = <double>[];
    for (var i = 0; i < x.length; i++) {
      final f = freq == null ? 1 : freq[i].round();
      if (f < 0) throw ArgumentError('Negative frequency');
      for (var k = 0; k < f; k++) {
        data.add(x[i]);
      }
    }
    if (data.isEmpty) throw ArgumentError('Total frequency is 0');
    data.sort();
    final n = data.length;
    final sum = data.fold(0.0, (s, e) => s + e);
    final mean = sum / n;
    final ss = data.fold(0.0, (s, e) => s + (e - mean) * (e - mean));
    double med(List<double> d) => d.isEmpty
        ? double.nan
        : d.length.isOdd
            ? d[d.length ~/ 2]
            : (d[d.length ~/ 2 - 1] + d[d.length ~/ 2]) / 2;
    final h = n ~/ 2;
    return OneVar._(
      n,
      mean,
      sum,
      data.fold(0.0, (s, e) => s + e * e),
      math.sqrt(ss / n),
      n > 1 ? math.sqrt(ss / (n - 1)) : double.nan,
      data.first,
      data.last,
      med(data),
      med(data.sublist(0, h)),
      med(data.sublist(n.isOdd ? h + 1 : h)),
    );
  }
}

enum RegType { linear, quadratic, logarithmic, exponential, power, inverse }

class Regression {
  final RegType type;
  final List<double> coef; // linear: [a, b] y=a+bx ; quadratic: [a,b,c] y=a+bx+cx^2
  final double r;
  Regression(this.type, this.coef, this.r);

  double predict(double x) => switch (type) {
        RegType.linear => coef[0] + coef[1] * x,
        RegType.quadratic => coef[0] + coef[1] * x + coef[2] * x * x,
        RegType.logarithmic => coef[0] + coef[1] * math.log(x),
        RegType.exponential => coef[0] * math.exp(coef[1] * x),
        RegType.power => coef[0] * math.pow(x, coef[1]).toDouble(),
        RegType.inverse => coef[0] + coef[1] / x,
      };

  /// Expression string in variable `x` for graphing the regression curve.
  String toExpression() => switch (type) {
        RegType.linear => '${coef[0]}+(${coef[1]})*x',
        RegType.quadratic => '${coef[0]}+(${coef[1]})*x+(${coef[2]})*x^2',
        RegType.logarithmic => '${coef[0]}+(${coef[1]})*ln(x)',
        RegType.exponential => '${coef[0]}*exp((${coef[1]})*x)',
        RegType.power => '${coef[0]}*x^(${coef[1]})',
        RegType.inverse => '${coef[0]}+(${coef[1]})/x',
      };

  /// Estimate x for a given y (returns real solutions).
  List<double> predictAllX(double y) {
    switch (type) {
      case RegType.linear:
        return coef[1] == 0 ? const [] : [(y - coef[0]) / coef[1]];
      case RegType.logarithmic:
        return coef[1] == 0 ? const [] : [math.exp((y - coef[0]) / coef[1])];
      case RegType.exponential:
        if (coef[0] == 0 || coef[1] == 0 || y / coef[0] <= 0) return const [];
        return [math.log(y / coef[0]) / coef[1]];
      case RegType.power:
        if (coef[0] == 0 || coef[1] == 0 || y / coef[0] <= 0) return const [];
        return [math.pow(y / coef[0], 1 / coef[1]).toDouble()];
      case RegType.inverse:
        return (y - coef[0]) == 0 ? const [] : [coef[1] / (y - coef[0])];
      case RegType.quadratic:
        final roots = polyRoots([coef[2], coef[1], coef[0] - y]);
        return [for (final z in roots) if (z.isReal) z.re];
    }
  }

  double? predictX(double y) {
    final xs = predictAllX(y);
    return xs.isEmpty ? null : xs.first;
  }
}

Regression regress(
  RegType t,
  List<double> x,
  List<double> y, {
  List<double>? freq,
}) {
  if (x.length != y.length) throw ArgumentError('Need paired data');
  final xs = <double>[];
  final ys = <double>[];
  for (var i = 0; i < x.length; i++) {
    final f = freq == null ? 1 : freq[i].round();
    if (f < 0) throw ArgumentError('Negative frequency');
    for (var k = 0; k < f; k++) {
      xs.add(x[i]);
      ys.add(y[i]);
    }
  }
  if (xs.length < 2) throw ArgumentError('Need at least 2 points');
  switch (t) {
    case RegType.linear:
      return _lin(t, xs, ys, (v) => v, (v) => v, (a, b) => [a, b]);
    case RegType.logarithmic:
      return _lin(t, xs, ys, math.log, (v) => v, (a, b) => [a, b]);
    case RegType.exponential:
      return _lin(t, xs, ys, (v) => v, math.log, (a, b) => [math.exp(a), b]);
    case RegType.power:
      return _lin(t, xs, ys, math.log, math.log, (a, b) => [math.exp(a), b]);
    case RegType.inverse:
      return _lin(t, xs, ys, (v) => 1 / v, (v) => v, (a, b) => [a, b]);
    case RegType.quadratic:
      if (xs.length < 3) throw ArgumentError('Need at least 3 points');
      final n = xs.length;
      double s(int p) => xs.fold(0.0, (acc, e) => acc + math.pow(e, p));
      double sy(int p) {
        var total = 0.0;
        for (var i = 0; i < n; i++) {
          total += math.pow(xs[i], p) * ys[i];
        }
        return total;
      }

      final sol = solveLinear([
        [n.toDouble(), s(1), s(2)],
        [s(1), s(2), s(3)],
        [s(2), s(3), s(4)],
      ], [
        sy(0),
        sy(1),
        sy(2),
      ]);
      if (sol == null) throw ArgumentError('Math ERROR');
      final my = ys.reduce((a, b) => a + b) / n;
      var ssRes = 0.0, ssTot = 0.0;
      for (var i = 0; i < n; i++) {
        final p = sol[0] + sol[1] * xs[i] + sol[2] * xs[i] * xs[i];
        ssRes += (ys[i] - p) * (ys[i] - p);
        ssTot += (ys[i] - my) * (ys[i] - my);
      }
      final r = ssTot == 0 ? 1.0 : math.sqrt(math.max(0, 1 - ssRes / ssTot));
      return Regression(t, sol, r);
  }
}

Regression _lin(
  RegType t,
  List<double> x,
  List<double> y,
  double Function(double) fx,
  double Function(double) fy,
  List<double> Function(double, double) mk,
) {
  final X = x.map(fx).toList(), Y = y.map(fy).toList();
  final n = X.length;
  final mx = X.reduce((a, b) => a + b) / n, my = Y.reduce((a, b) => a + b) / n;
  var sxy = 0.0, sxx = 0.0, syy = 0.0;
  for (var i = 0; i < n; i++) {
    sxy += (X[i] - mx) * (Y[i] - my);
    sxx += (X[i] - mx) * (X[i] - mx);
    syy += (Y[i] - my) * (Y[i] - my);
  }
  final b = sxy / sxx, a = my - b * mx;
  final denom = math.sqrt(sxx * syy);
  return Regression(t, mk(a, b), denom == 0 ? 1.0 : sxy / denom);
}

/// High-precision Normal distribution helpers (15-digit Gauss-Legendre erf /
/// continued-fraction erfc + Halley inverse CDF for 14+ digit accuracy).
double normalPdf(double x, [double mu = 0, double sigma = 1]) =>
    ds.NormalDistribution(mu, sigma).probability(x);

double normalCdf(double x, [double mu = 0, double sigma = 1]) =>
    0.5 * _erfcExact(-(x - mu) / (sigma * math.sqrt2));

double normalCdfRange(double lo, double hi, [double mu = 0, double sigma = 1]) =>
    normalCdf(hi, mu, sigma) - normalCdf(lo, mu, sigma);

double inverseNormal(double area, [double mu = 0, double sigma = 1]) {
  if (area <= 0 || area >= 1 || !area.isFinite || sigma <= 0) {
    throw ArgumentError('Invalid inverseNormal args');
  }
  var z = (const ds.NormalDistribution(0, 1).inverseCumulativeProbability(area));
  for (var i = 0; i < 4; i++) {
    final err = normalCdf(z) - area;
    final pdf = math.exp(-0.5 * z * z) / math.sqrt(2 * math.pi);
    final u = err / pdf;
    z -= u / (1 + 0.5 * z * u);
  }
  return mu + sigma * z;
}

/// 15-digit accurate complementary error function:
/// - For |x| <= 5: 2-panel 12-point Gauss-Legendre integration of 2/sqrt(pi)*exp(-t^2).
/// - For |x| > 5: Legendre continued fraction for erfc(|x|).
double _erfcExact(double x) {
  final ax = x.abs();
  if (ax == 0) return 1.0;
  if (ax <= 5.0) {
    // 12-point Gauss-Legendre nodes/weights on [-1, 1]
    const nodes = [
      -0.98156063424671925069,
      -0.90411725637047485668,
      -0.76990267419430468704,
      -0.58731795428661744730,
      -0.36783149899818019375,
      -0.12523340851146891547,
      0.12523340851146891547,
      0.36783149899818019375,
      0.58731795428661744730,
      0.76990267419430468704,
      0.90411725637047485668,
      0.98156063424671925069,
    ];
    const weights = [
      0.04717533638651182719,
      0.10693932599531843096,
      0.16007832854334622633,
      0.20316742672306592175,
      0.23349253653835480876,
      0.24914704581340278500,
      0.24914704581340278500,
      0.23349253653835480876,
      0.20316742672306592175,
      0.16007832854334622633,
      0.10693932599531843096,
      0.04717533638651182719,
    ];
    double panel(double a, double b) {
      final mid = 0.5 * (a + b);
      final half = 0.5 * (b - a);
      var s = 0.0;
      for (var i = 0; i < nodes.length; i++) {
        final t = mid + half * nodes[i];
        s += weights[i] * math.exp(-t * t);
      }
      return half * s;
    }

    final mid = 0.5 * ax;
    final erfVal = (2.0 / math.sqrt(math.pi)) * (panel(0, mid) + panel(mid, ax));
    return x >= 0 ? 1.0 - erfVal : 1.0 + erfVal;
  }

  // Continued fraction (modified Lentz) for erfc(ax), ax > 5
  var f = ax;
  for (var k = 24; k >= 1; k--) {
    f = ax + (0.5 * k) / f;
  }
  final tail = math.exp(-ax * ax) / (math.sqrt(math.pi) * f);
  return x >= 0 ? tail : 2.0 - tail;
}

double _lgamma(double z) {
  const c = [
    0.99999999999980993,
    676.5203681218851,
    -1259.1392167224028,
    771.32342877765313,
    -176.61502916214059,
    12.507343278686905,
    -0.13857109526572012,
    9.9843695780195716e-6,
    1.5056327351493116e-7,
  ];
  final x = z - 1;
  var a = c[0];
  final t = x + 7.5;
  for (var i = 1; i < c.length; i++) {
    a += c[i] / (x + i);
  }
  return 0.5 * math.log(2 * math.pi) + (x + 0.5) * math.log(t) - t + math.log(a);
}

double binomialPmf(int n, int k, double p) {
  if (n < 0 || p < 0 || p > 1) throw ArgumentError('Invalid binomial parameters');
  if (k < 0 || k > n) return 0;
  if (n <= 100) return ds.BinomialDistribution(n, p).probability(k);
  if (p == 0) return k == 0 ? 1.0 : 0.0;
  if (p == 1) return k == n ? 1.0 : 0.0;
  final logC = _lgamma(n + 1.0) - _lgamma(k + 1.0) - _lgamma(n - k + 1.0);
  return math.exp(logC + k * math.log(p) + (n - k) * math.log(1 - p));
}

double binomialCdf(int n, int k, double p) {
  if (n < 0 || p < 0 || p > 1) throw ArgumentError('Invalid binomial parameters');
  if (k < 0) return 0;
  if (k >= n) return 1;
  var s = 0.0;
  for (var i = 0; i <= k; i++) {
    s += binomialPmf(n, i, p);
  }
  return s.clamp(0.0, 1.0);
}

double poissonPmf(int k, double lambda) {
  if (lambda < 0) throw ArgumentError('Invalid Poisson lambda');
  if (k < 0) return 0;
  if (k <= 100 && lambda > 0) return ds.PoissonDistribution(lambda).probability(k);
  if (lambda == 0) return k == 0 ? 1.0 : 0.0;
  return math.exp(-lambda + k * math.log(lambda) - _lgamma(k + 1.0));
}

double poissonCdf(int k, double lambda) {
  if (lambda < 0) throw ArgumentError('Invalid Poisson lambda');
  if (k < 0) return 0;
  var s = 0.0;
  for (var i = 0; i <= k; i++) {
    s += poissonPmf(i, lambda);
  }
  return s.clamp(0.0, 1.0);
}
