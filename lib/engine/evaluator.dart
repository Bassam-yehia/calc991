/// Numeric evaluator for the real and complex domains.
library;

import 'dart:math' as math;
import 'ast.dart';
import 'complex.dart';

enum AngleMode { deg, rad, gra }

class EvalException implements Exception {
  final String message;
  EvalException(this.message);
  @override
  String toString() => message;
}

class EvalContext {
  AngleMode angle;
  final Map<String, double> vars;
  double ans;
  Complex complexAns;
  EvalContext({
    this.angle = AngleMode.deg,
    Map<String, double>? vars,
    this.ans = 0,
    Complex? complexAns,
  })  : vars = vars ?? {},
        complexAns = complexAns ?? Complex(ans);
  EvalContext copyWith(Map<String, double> extra) => EvalContext(
        angle: angle,
        vars: {...vars, ...extra},
        ans: ans,
        complexAns: complexAns,
      );
}

double _toRad(double x, AngleMode m) => switch (m) {
      AngleMode.deg => x * math.pi / 180,
      AngleMode.rad => x,
      AngleMode.gra => x * math.pi / 200,
    };
double _fromRad(double x, AngleMode m) => switch (m) {
      AngleMode.deg => x * 180 / math.pi,
      AngleMode.rad => x,
      AngleMode.gra => x * 200 / math.pi,
    };

double _sinh(double x) => (math.exp(x) - math.exp(-x)) / 2;
double _cosh(double x) => (math.exp(x) + math.exp(-x)) / 2;
double _gcd(double a, double b) {
  a = a.abs();
  b = b.abs();
  while (b != 0) {
    final t = a % b;
    a = b;
    b = t;
  }
  return a;
}

double _fact(double x) {
  if (x < 0) throw EvalException('Math ERROR');
  if (x == x.roundToDouble() && x <= 170) {
    var r = 1.0;
    for (var i = 2; i <= x; i++) {
      r *= i;
    }
    return r;
  }
  return gammaFn(x + 1);
}

/// Evaluate [n] to a real number. Throws [EvalException] for Math ERROR.
double evalReal(Node n, EvalContext ctx) {
  switch (n) {
    case Num(value: final v):
      return v;
    case Const(name: final c):
      return switch (c) {
        'pi' => math.pi,
        'e' => math.e,
        'Ans' => ctx.ans,
        'inf' => double.infinity,
        'RanHash' => math.Random().nextDouble(),
        'i' => throw EvalException('Math ERROR (complex)'),
        _ => throw EvalException('Unknown constant $c'),
      };
    case Var(name: final x):
      final v = ctx.vars[x];
      if (v == null) throw EvalException('Variable $x is undefined');
      return v;
    case Neg(arg: final a):
      return -evalReal(a, ctx);
    case Fact(arg: final a):
      return _fact(evalReal(a, ctx));
    case Bin(op: final o, left: final l, right: final r):
      final a = evalReal(l, ctx), b = evalReal(r, ctx);
      switch (o) {
        case '+':
          return a + b;
        case '-':
          return a - b;
        case '*':
          return a * b;
        case '/':
          if (b == 0) throw EvalException('Math ERROR');
          return a / b;
        case '∠':
          throw EvalException('Math ERROR (complex)');
        case '^':
          final v = math.pow(a, b).toDouble();
          if (v.isNaN) throw EvalException('Math ERROR');
          return v;
      }
      throw EvalException('bad op $o');
    case Call(name: final f, args: final args):
      return _call(f, args, ctx);
  }
}

double _call(String f, List<Node> args, EvalContext ctx) {
  double a(int i) {
    if (i >= args.length) throw EvalException('Syntax ERROR');
    return evalReal(args[i], ctx);
  }
  double chk(double v) {
    if (v.isNaN || v.isInfinite) throw EvalException('Math ERROR');
    return v;
  }

  double? exactTrigDeg(int deg) {
    final d = ((deg % 360) + 360) % 360;
    return switch (f) {
      'sin' => switch (d) {
          0 || 180 => 0.0,
          90 => 1.0,
          270 => -1.0,
          30 || 150 => 0.5,
          210 || 330 => -0.5,
          _ => null,
        },
      'cos' => switch (d) {
          90 || 270 => 0.0,
          0 => 1.0,
          180 => -1.0,
          60 || 300 => 0.5,
          120 || 240 => -0.5,
          _ => null,
        },
      'tan' => switch (d) {
          0 || 180 => 0.0,
          45 || 225 => 1.0,
          135 || 315 => -1.0,
          90 || 270 => throw EvalException('Math ERROR'),
          _ => null,
        },
      'sec' => switch (d) {
          0 => 1.0,
          180 => -1.0,
          60 || 300 => 2.0,
          120 || 240 => -2.0,
          90 || 270 => throw EvalException('Math ERROR'),
          _ => null,
        },
      'csc' => switch (d) {
          90 => 1.0,
          270 => -1.0,
          30 || 150 => 2.0,
          210 || 330 => -2.0,
          0 || 180 => throw EvalException('Math ERROR'),
          _ => null,
        },
      'cot' => switch (d) {
          90 || 270 => 0.0,
          45 || 225 => 1.0,
          135 || 315 => -1.0,
          0 || 180 => throw EvalException('Math ERROR'),
          _ => null,
        },
      _ => null,
    };
  }

  double trigEval() {
    final x = a(0);
    if (!x.isFinite) throw EvalException('Math ERROR');
    switch (ctx.angle) {
      case AngleMode.deg:
        final d = ((x % 360.0) + 360.0) % 360.0;
        const special = [
          0, 30, 45, 60, 90, 120, 135, 150, 180, 210, 225, 240, 270, 300, 315, 330, 360
        ];
        for (final s in special) {
          if ((d - s).abs() < 1e-12) {
            final ex = exactTrigDeg(s);
            if (ex != null) return ex;
          }
        }
      case AngleMode.gra:
        final g = ((x % 400.0) + 400.0) % 400.0;
        final k = (g / 50.0).round() % 8;
        if ((g - k * 50.0).abs() < 1e-12) {
          final ex = exactTrigDeg(k * 45);
          if (ex != null) return ex;
        }
      case AngleMode.rad:
        if (x.abs() > 1e-12 && x.abs() < 1e9) {
          final q = x / (math.pi / 2);
          final rq = q.roundToDouble();
          if ((q - rq).abs() <= 2e-15 * math.max(1.0, q.abs())) {
            final k = ((rq.round() % 4) + 4) % 4;
            final ex = exactTrigDeg(k * 90);
            if (ex != null) return ex;
          }
        }
    }
    final r = _toRad(x, ctx.angle);
    return switch (f) {
      'sin' => chk(math.sin(r)),
      'cos' => chk(math.cos(r)),
      'tan' => () {
          if (math.cos(r).abs() < 1e-15) throw EvalException('Math ERROR');
          return math.tan(r);
        }(),
      'sec' => () {
          final c = math.cos(r);
          if (c.abs() < 1e-15) throw EvalException('Math ERROR');
          return 1 / c;
        }(),
      'csc' => () {
          final s = math.sin(r);
          if (s.abs() < 1e-15) throw EvalException('Math ERROR');
          return 1 / s;
        }(),
      _ => () {
          final s = math.sin(r);
          if (s.abs() < 1e-15) throw EvalException('Math ERROR');
          return math.cos(r) / s;
        }(),
    };
  }

  switch (f) {
    case 'sin' || 'cos' || 'tan' || 'sec' || 'csc' || 'cot':
      return trigEval();
    case 'asin':
      return chk(_fromRad(math.asin(a(0)), ctx.angle));
    case 'acos':
      return chk(_fromRad(math.acos(a(0)), ctx.angle));
    case 'atan':
      return _fromRad(math.atan(a(0)), ctx.angle);
    case 'asec':
      final x = a(0);
      if (x.abs() < 1) throw EvalException('Math ERROR');
      return chk(_fromRad(math.acos(1 / x), ctx.angle));
    case 'acsc':
      final x = a(0);
      if (x.abs() < 1) throw EvalException('Math ERROR');
      return chk(_fromRad(math.asin(1 / x), ctx.angle));
    case 'acot':
      final x = a(0);
      final rad = x == 0 ? math.pi / 2 : (x > 0 ? math.atan(1 / x) : math.pi + math.atan(1 / x));
      return _fromRad(rad, ctx.angle);
    case 'sinh':
      return _sinh(a(0));
    case 'cosh':
      return _cosh(a(0));
    case 'tanh':
      final x = a(0);
      return _sinh(x) / _cosh(x);
    case 'sech':
      return 1 / _cosh(a(0));
    case 'csch':
      final s = _sinh(a(0));
      if (s == 0) throw EvalException('Math ERROR');
      return 1 / s;
    case 'coth':
      final s = _sinh(a(0));
      if (s == 0) throw EvalException('Math ERROR');
      return _cosh(a(0)) / s;
    case 'asinh':
      final x = a(0);
      return math.log(x + math.sqrt(x * x + 1));
    case 'acosh':
      final x = a(0);
      return chk(math.log(x + math.sqrt(x * x - 1)));
    case 'atanh':
      final x = a(0);
      return chk(0.5 * math.log((1 + x) / (1 - x)));
    case 'asech':
      final x = a(0);
      if (x <= 0 || x > 1) throw EvalException('Math ERROR');
      return math.log((1 + math.sqrt(1 - x * x)) / x);
    case 'acsch':
      final x = a(0);
      if (x == 0) throw EvalException('Math ERROR');
      return math.log(1 / x + math.sqrt(1 / (x * x) + 1));
    case 'acoth':
      final x = a(0);
      if (x.abs() <= 1) throw EvalException('Math ERROR');
      return 0.5 * math.log((x + 1) / (x - 1));
    case 'erf':
      return _erfReal(a(0));
    case 'erfc':
      return 1.0 - _erfReal(a(0));
    case 'ln':
      final x = a(0);
      if (x <= 0) throw EvalException('Math ERROR');
      return math.log(x);
    case 'log':
      final x = a(0);
      if (x <= 0) throw EvalException('Math ERROR');
      if (args.length == 2) return math.log(x) / math.log(a(1));
      return math.log(x) / math.ln10;
    case 'exp':
      return math.exp(a(0));
    case 'sqrt':
      final x = a(0);
      if (x < 0) throw EvalException('Math ERROR');
      return math.sqrt(x);
    case 'cbrt':
      final x = a(0);
      return x < 0 ? -math.pow(-x, 1 / 3).toDouble() : math.pow(x, 1 / 3).toDouble();
    case 'root':
      final x = a(1), k = a(0);
      return x < 0 && k % 2 == 1
          ? -math.pow(-x, 1 / k).toDouble()
          : chk(math.pow(x, 1 / k).toDouble());
    case 'abs':
      return a(0).abs();
    case 'Re':
      return a(0);
    case 'Im':
      return 0.0;
    case 'dms':
      if (args.isEmpty || args.length > 3) throw EvalException('Syntax ERROR');
      final d = a(0);
      final m = args.length > 1 ? a(1) : 0.0;
      final s = args.length > 2 ? a(2) : 0.0;
      final sg = d < 0 ? -1.0 : 1.0;
      return sg * (d.abs() + m.abs() / 60.0 + s.abs() / 3600.0);
    case 'floor':
      return a(0).floorToDouble();
    case 'ceil':
      return a(0).ceilToDouble();
    case 'round':
      return a(0).roundToDouble();
    case 'sign':
      return a(0).sign;
    case 'mod':
      return a(0) % a(1);
    case 'gcd':
      return _gcd(a(0), a(1));
    case 'lcm':
      final x = a(0), y = a(1);
      return (x * y).abs() / _gcd(x, y);
    case 'nPr':
      final n = a(0), r = a(1);
      if (r > n || n < 0 || r < 0) throw EvalException('Math ERROR');
      return (_fact(n) / _fact(n - r)).roundToDouble();
    case 'nCr':
      final n = a(0), r = a(1);
      if (r > n || n < 0 || r < 0) throw EvalException('Math ERROR');
      return (_fact(n) / (_fact(r) * _fact(n - r))).roundToDouble();
    case 'rand':
      return args.isEmpty
          ? math.Random().nextDouble()
          : a(0) * math.Random().nextDouble();
    case 'randInt':
      final lo = a(0).round(), hi = a(1).round();
      if (hi < lo) throw EvalException('Math ERROR');
      return (lo + math.Random().nextInt(hi - lo + 1)).toDouble();
    default:
      throw EvalException('Cannot evaluate $f() numerically here');
  }
}

/// Complex-domain evaluation (CMPLX mode). Angles use radians internally
/// unless ctx.angle says otherwise for trig of real arguments.
Complex evalComplex(Node n, EvalContext ctx) {
  switch (n) {
    case Num(value: final v):
      return Complex(v);
    case Const(name: final c):
      return switch (c) {
        'i' => Complex.i,
        'pi' => const Complex(math.pi),
        'e' => const Complex(math.e),
        'Ans' => ctx.complexAns,
        'inf' => const Complex(double.infinity),
        'RanHash' => Complex(math.Random().nextDouble()),
        _ => throw EvalException('Unknown constant $c'),
      };
    case Var(name: final x):
      final v = ctx.vars[x];
      if (v == null) throw EvalException('Variable $x is undefined');
      return Complex(v);
    case Neg(arg: final a):
      return -evalComplex(a, ctx);
    case Fact(arg: final a):
      return Complex(_fact(evalComplex(a, ctx).re));
    case Bin(op: final o, left: final l, right: final r):
      final a = evalComplex(l, ctx), b = evalComplex(r, ctx);
      return switch (o) {
        '+' => a + b,
        '-' => a - b,
        '*' => a * b,
        '/' => b.abs == 0 ? throw EvalException('Math ERROR') : a / b,
        '∠' => () {
            final rad = _toRad(b.re, ctx.angle);
            return a * Complex(math.cos(rad), math.sin(rad));
          }(),
        _ => a.pow(b),
      };
    case Call(name: final f, args: final args):
      if (f == 'rand' || f == 'randInt' || f == 'dms') {
        return Complex(_call(f, args, ctx));
      }
      if (args.isEmpty) throw EvalException('Syntax ERROR');
      final z = evalComplex(args[0], ctx);
      switch (f) {
        case 'sqrt':
          return z.sqrt();
        case 'exp':
          return z.exp();
        case 'ln':
          return z.ln();
        case 'abs':
          return Complex(z.abs);
        case 'arg':
          return Complex(_fromRad(z.arg, ctx.angle));
        case 'conj':
          return z.conj;
        case 'Re':
          return Complex(z.re);
        case 'Im':
          return Complex(z.im);
        case 'sin':
          return z.isReal ? Complex(_call(f, args, ctx)) : z.sin();
        case 'cos':
          return z.isReal ? Complex(_call(f, args, ctx)) : z.cos();
        case 'tan':
          if (z.isReal) return Complex(_call(f, args, ctx));
          try {
            return z.tan();
          } catch (_) {
            throw EvalException('Math ERROR');
          }
        case 'sinh':
          return z.sinh();
        case 'cosh':
          return z.cosh();
        case 'tanh':
          try {
            return z.tanh();
          } catch (_) {
            throw EvalException('Math ERROR');
          }
        case 'sec':
          final c = z.isReal ? Complex(_call('cos', args, ctx)) : z.cos();
          if (c.abs < 1e-15) throw EvalException('Math ERROR');
          return const Complex(1) / c;
        case 'csc':
          final s = z.isReal ? Complex(_call('sin', args, ctx)) : z.sin();
          if (s.abs < 1e-15) throw EvalException('Math ERROR');
          return const Complex(1) / s;
        case 'cot':
          final s = z.isReal ? Complex(_call('sin', args, ctx)) : z.sin();
          if (s.abs < 1e-15) throw EvalException('Math ERROR');
          final c = z.isReal ? Complex(_call('cos', args, ctx)) : z.cos();
          return c / s;
        default:
          return Complex(_call(f, args, ctx));
      }
  }
}

double _erfReal(double x) {
  final sign = x < 0 ? -1.0 : 1.0;
  final ax = x.abs();
  final t = 1.0 / (1.0 + 0.3275911 * ax);
  final y = 1.0 -
      (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t +
              0.254829592) *
          t *
          math.exp(-ax * ax);
  return sign * y;
}
