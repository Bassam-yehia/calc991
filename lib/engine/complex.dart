import 'dart:math' as math;

import 'evaluator.dart';

/// Minimal complex number type for CMPLX mode.
class Complex {
  final double re, im;
  const Complex(this.re, [this.im = 0]);
  static const i = Complex(0, 1);

  Complex operator +(Complex o) => Complex(re + o.re, im + o.im);
  Complex operator -(Complex o) => Complex(re - o.re, im - o.im);
  Complex operator *(Complex o) =>
      Complex(re * o.re - im * o.im, re * o.im + im * o.re);
  Complex operator /(Complex o) {
    final d = o.re * o.re + o.im * o.im;
    return Complex((re * o.re + im * o.im) / d, (im * o.re - re * o.im) / d);
  }

  Complex operator -() => Complex(re == 0 ? 0.0 : -re, im == 0 ? 0.0 : -im);
  double get abs => math.sqrt(re * re + im * im);
  double get arg => math.atan2(im == 0 ? 0.0 : im, re == 0 ? 0.0 : re);
  Complex get conj => Complex(re, -im);
  bool get isReal => im.abs() < 1e-12;

  Complex pow(Complex e) {
    if (re == 0 && im == 0) return e.re == 0 && e.im == 0 ? const Complex(1) : const Complex(0);
    return exp(e * ln());
  }

  Complex exp([Complex? z]) {
    final w = z ?? this;
    final m = math.exp(w.re);
    return Complex(m * math.cos(w.im), m * math.sin(w.im));
  }

  Complex ln() => Complex(math.log(abs), arg);
  Complex sqrt() {
    final r = math.sqrt(abs);
    final a = arg / 2;
    return Complex(r * math.cos(a), r * math.sin(a));
  }

  Complex sin() => Complex(math.sin(re) * _cosh(im), math.cos(re) * _sinh(im));
  Complex cos() => Complex(math.cos(re) * _cosh(im), -math.sin(re) * _sinh(im));
  Complex tan() {
    final c = cos();
    if (c.abs < 1e-15) throw RangeError('tan pole');
    return sin() / c;
  }

  Complex sinh() => Complex(_sinh(re) * math.cos(im), _cosh(re) * math.sin(im));
  Complex cosh() => Complex(_cosh(re) * math.cos(im), _sinh(re) * math.sin(im));
  Complex tanh() {
    final c = cosh();
    if (c.abs < 1e-15) throw RangeError('tanh pole');
    return sinh() / c;
  }

  static double _sinh(double x) => (math.exp(x) - math.exp(-x)) / 2;
  static double _cosh(double x) => (math.exp(x) + math.exp(-x)) / 2;

  String toRect([int digits = 10]) {
    String f(double d) {
      final s = double.parse(d.toStringAsPrecision(digits));
      if (s == 0) return '0';
      return s == s.roundToDouble() && s.abs() < 1e15 ? s.toInt().toString() : s.toString();
    }

    if (im.abs() < 1e-12) return f(re);
    final imAbs = im.abs();
    final ims = (imAbs - 1).abs() < 1e-12 ? '' : f(imAbs);
    if (re.abs() < 1e-12) return '${im < 0 ? '-' : ''}${ims}i';
    return '${f(re)}${im < 0 ? '-' : '+'}${ims}i';
  }

  String toPolar([int digits = 10]) =>
      '${double.parse(abs.toStringAsPrecision(digits))}∠${double.parse(arg.toStringAsPrecision(digits))}';

  String toPolarAngle(AngleMode mode, [int digits = 10]) {
    String f(double d) {
      final s = double.parse(d.toStringAsPrecision(digits));
      if (s == 0) return '0';
      return s == s.roundToDouble() && s.abs() < 1e15 ? s.toInt().toString() : s.toString();
    }

    final theta = switch (mode) {
      AngleMode.deg => arg * 180 / math.pi,
      AngleMode.rad => arg,
      AngleMode.gra => arg * 200 / math.pi,
    };
    return '${f(abs)}∠${f(theta)}';
  }

  String toPolarLatex(AngleMode mode, [int digits = 10]) {
    final base = toPolarAngle(mode, digits);
    final unit = mode == AngleMode.deg ? r'^\circ' : '';
    return '${base.replaceFirst('∠', r'\angle ')}$unit';
  }

  @override
  String toString() => toRect();
}
