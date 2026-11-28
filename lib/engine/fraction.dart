/// Exact rational recovery so results can be shown as textbook fractions
/// (and so S<->D toggling works like the real calculator).
library;

import 'dart:math' as math;

class Frac {
  final int num, den;
  const Frac(this.num, this.den);
  bool get isMixedCandidate => den > 1 && num.abs() > den;

  @override
  String toString() => den == 1 ? '$num' : '$num/$den';
  String toLatex() => den == 1 ? '$num' : (num < 0 ? '-\\frac{${-num}}{$den}' : '\\frac{$num}{$den}');

  String toMixedString() {
    if (!isMixedCandidate) return toString();
    final sg = num < 0 ? '-' : '';
    final a = num.abs();
    final whole = a ~/ den;
    final rem = a % den;
    return '$sg$whole $rem/$den';
  }

  String toMixedLatex() {
    if (!isMixedCandidate) return toLatex();
    final sg = num < 0 ? '-' : '';
    final a = num.abs();
    final whole = a ~/ den;
    final rem = a % den;
    return '$sg$whole\\frac{$rem}{$den}';
  }
}

/// Continued-fraction approximation; returns null if [x] is not (close to) a
/// rational with denominator <= [maxDen].
Frac? toFraction(double x, {int maxDen = 100000, double tol = 1e-12}) {
  if (x.isNaN || x.isInfinite) return null;
  final neg = x < 0;
  var v = x.abs();
  var h1 = 1, h0 = 0, k1 = 0, k0 = 1;
  var b = v;
  for (var i = 0; i < 40; i++) {
    final a = b.floor();
    final h2 = a * h1 + h0, k2 = a * k1 + k0;
    if (k2 > maxDen) return null;
    h0 = h1; h1 = h2; k0 = k1; k1 = k2;
    if ((v - h1 / k1).abs() <= tol * math.max(1, v)) {
      return Frac(neg ? -h1 : h1, k1);
    }
    final frac = b - a;
    if (frac == 0) break;
    b = 1 / frac;
  }
  return null;
}

/// Format a decimal angle in sexagesimal degrees-minutes-seconds (D°M′S″).
({String text, String latex}) formatDms(double v) {
  if (v.isNaN || v.isInfinite) {
    return (text: 'Math ERROR', latex: r'\mathrm{Math\ ERROR}');
  }
  final sg = v < 0 ? '-' : '';
  final absVal = v.abs();
  var deg = absVal.floor();
  final remMin = (absVal - deg) * 60.0;
  var min = remMin.floor();
  var sec = (remMin - min) * 60.0;
  // Carry rounding at 60 boundary
  sec = double.parse(sec.toStringAsFixed(2));
  if (sec >= 60.0) {
    sec -= 60.0;
    min += 1;
  }
  if (min >= 60) {
    min -= 60;
    deg += 1;
  }
  final secStr = (sec - sec.roundToDouble()).abs() < 1e-6
      ? sec.round().toString()
      : sec.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  return (
    text: '$sg$deg°$min′$secStr″',
    latex: '$sg$deg^\\circ $min\'$secStr\'\'',
  );
}

/// Format [v] in engineering notation (exponent always a multiple of 3).
({String text, String latex}) formatEng(
  double v, {
  int digits = 10,
  int shift = 0,
}) {
  if (v.isNaN) return (text: 'Math ERROR', latex: r'\mathrm{Math\ ERROR}');
  if (v.isInfinite) {
    return v > 0
        ? (text: '∞', latex: r'\infty')
        : (text: '-∞', latex: r'-\infty');
  }
  if (v == 0) return (text: '0×10^0', latex: r'0\times 10^{0}');
  final rawExp = (math.log(v.abs()) / math.ln10).floor();
  var engExp = (rawExp / 3).floor() * 3 + shift * 3;
  var mant = v / math.pow(10, engExp);
  final r = double.parse(mant.toStringAsPrecision(digits));
  if (shift == 0 && r.abs() >= 1000) {
    engExp += 3;
    mant = v / math.pow(10, engExp);
  }
  final clean = double.parse(mant.toStringAsPrecision(digits));
  final mantStr = (clean == clean.roundToDouble() && clean.abs() < 1e12)
      ? clean.toInt().toString()
      : clean.toString();
  return (
    text: '$mantStr×10^$engExp',
    latex: '$mantStr\\times 10^{$engExp}',
  );
}

/// Exact textbook form of a decimal: fraction, rational multiple of pi, or
/// a*sqrt(b)/c. Returns null if nothing simple matches.
/// TODO: add logs, e^k and nested radicals.
({String text, String latex})? exactForm(double x) {
  if (x == 0) return null;
  final f = toFraction(x);
  if (f != null) return (text: f.toString(), latex: f.toLatex());
  final sg = x < 0 ? '-' : '';
  final p = toFraction(x / math.pi, maxDen: 360);
  if (p != null && p.num != 0) {
    final n = p.num.abs() == 1 ? '' : '${p.num.abs()}';
    final tx = p.den == 1 ? '$sg$nπ' : '$sg$nπ/${p.den}';
    final lx = p.den == 1 ? '$sg$n\\pi' : '$sg\\frac{$n\\pi}{${p.den}}';
    return (text: tx, latex: lx);
  }
  // a*sqrt(b)/c : x^2 = a^2 b / c^2 -> rational
  final sq = toFraction(x * x, maxDen: 400);
  if (sq != null && sq.num > 0) {
    // sqrt(num/den) = sqrt(num*den)/den
    var n = sq.num * sq.den;
    final d = sq.den;
    var out = 1;
    for (var k = 2; k * k <= n; k++) {
      while (n % (k * k) == 0) {
        n ~/= k * k;
        out *= k;
      }
    }
    if (n == 1) return null;
    final a = out == 1 ? '' : '$out';
    final tx = d == 1 ? '$sg$a√$n' : '$sg$a√$n/$d';
    final lx = d == 1 ? '$sg$a\\sqrt{$n}' : '$sg\\frac{$a\\sqrt{$n}}{$d}';
    return (text: tx, latex: lx);
  }
  return null;
}
