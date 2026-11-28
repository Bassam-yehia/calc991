/// Facade used by the UI: takes the expression string typed by the user and
/// returns a [CalcResult] (plain text + LaTeX for natural display).
///
/// Structured operators (written by the keypad templates):
///   diff(f, x)            symbolic derivative            -> expression
///   diff(f, x, a)         derivative at a point          -> number
///   int(f, x)             indefinite integral (+ C)      -> expression
///   int(f, x, a, b)       definite integral              -> exact or number
///   lim(f, x, a[, dir])   limit (a may be inf / -inf)    -> number
///   sum(f, k, a, b)       finite series
///   prod(f, k, a, b)      finite product
///   solve(f, x[, guess])  SOLVE for f = 0 (use "lhs=rhs" via [evaluate])
library;

import 'dart:math' as math;
import 'ast.dart';
import 'complex.dart';
import 'evaluator.dart';
import 'exath_symbolic_backend.dart';
import 'fraction.dart';
import 'numeric.dart';
import 'parser.dart';
import 'solver.dart';
import 'symbolic.dart';

enum CalcMode { comp, cmplx, base, stat, matrix, vector, table, eqn, dist }

enum DisplayFormat { exactIfPossible, decimal }

enum NumberFormatMode { norm1, norm2, fix, sci }

enum ComplexFormat { rect, polar }

class CalcResult {
  final String text; // plain text, e.g. "3/4" or "x^2/2+C"
  final String latex; // LaTeX for flutter_math_fork
  final double? value; // numeric value when scalar
  final Complex? complexValue; // numeric complex value when complex
  final bool exact; // true if text is an exact form (fraction, pi multiple, symbolic)
  final List<String> alternatives; // e.g. multiple roots
  const CalcResult(
    this.text,
    this.latex, {
    this.value,
    this.complexValue,
    this.exact = false,
    this.alternatives = const [],
  });
}

class CalcError implements Exception {
  final String message;
  CalcError(this.message);
  @override
  String toString() => message;
}

class CalculatorEngine {
  AngleMode angle = AngleMode.deg;
  DisplayFormat format = DisplayFormat.exactIfPossible;
  NumberFormatMode numberFormatMode = NumberFormatMode.norm2;
  int numberFormatParam = 9; // 0..9 for fix, 1..10 for sci
  ComplexFormat complexFormat = ComplexFormat.rect;
  bool complexMode = false;
  int digits = 10;
  double ans = 0;
  Complex complexAns = const Complex(0);
  final Map<String, double> memory = {for (final c in 'ABCDEFXYM'.split('')) c: 0};
  final SymbolicBackend symbolic;

  CalculatorEngine({SymbolicBackend? symbolic})
      : symbolic = symbolic ?? ExathSymbolicBackend();

  void storeVar(String name, double value) {
    if (!memory.containsKey(name)) throw CalcError('Unknown variable $name');
    memory[name] = value;
  }

  double memoryAdd(double delta) {
    final next = (memory['M'] ?? 0) + delta;
    memory['M'] = next;
    return next;
  }

  String formatCurrent(double v) => formatWithMode(
        v,
        mode: numberFormatMode,
        param: numberFormatParam,
        digits: digits,
      );

  String formatCurrentLatex(double v) => formatWithMode(
        v,
        mode: numberFormatMode,
        param: numberFormatParam,
        digits: digits,
        latex: true,
      );

  EvalContext get _ctx => EvalContext(
        angle: angle,
        ans: ans,
        complexAns: complexAns,
        vars: {...memory},
      );

  /// Calculus operators always work in radians (as on the real calculator).
  EvalContext get _rad => EvalContext(
        angle: AngleMode.rad,
        ans: ans,
        complexAns: complexAns,
        vars: {...memory},
      );

  /// Evaluate user input. Supports "lhs=rhs" (treated as SOLVE when it
  /// contains a variable) and the structured operators above.
  CalcResult evaluate(String input) {
    try {
      var src = input.trim();
      if (src.contains('=')) {
        final parts = src.split('=');
        if (parts.length != 2) throw CalcError('Syntax ERROR');
        src = 'solve((${parts[0]})-(${parts[1]}),x)';
      }
      src = autoCloseParentheses(src);
      final node = parseExpression(src);
      final r = _run(node);
      if (r.complexValue != null) {
        complexAns = r.complexValue!;
        if (r.complexValue!.isReal) ans = r.complexValue!.re;
      } else if (r.value != null) {
        ans = r.value!;
        complexAns = Complex(r.value!);
      }
      return r;
    } on ParseException catch (e) {
      throw CalcError(e.toString());
    } on EvalException catch (e) {
      throw CalcError(e.message.startsWith('Math') ? 'Math ERROR' : e.message);
    } on UnsupportedError catch (e) {
      throw CalcError('Not supported yet: ${e.message}');
    }
  }

  /// Non-mutating live preview evaluation while typing; returns null when the
  /// expression is incomplete, errors, contains random functions, or is a plain number.
  CalcResult? evaluatePreview(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.contains('rand') ||
        trimmed.contains('Ran#') ||
        trimmed.contains('RanHash')) {
      return null;
    }
    final savedAns = ans;
    final savedComplex = complexAns;
    try {
      var src = trimmed;
      if (src.contains('=')) return null;
      src = autoCloseParentheses(src);
      final node = parseExpression(src);
      if (node is Num) return null;
      return _run(node);
    } catch (_) {
      return null;
    } finally {
      ans = savedAns;
      complexAns = savedComplex;
    }
  }

  /// Extract distinct free variable names for CALC / SOLVE prompts.
  List<String> extractVariables(String input) {
    var src = input.trim();
    if (src.isEmpty) return const [];
    if (src.contains('=')) {
      final parts = src.split('=');
      if (parts.length == 2) {
        src = '(${parts[0]})-(${parts[1]})';
      }
    }
    final Node node;
    try {
      node = parseExpression(autoCloseParentheses(src));
    } catch (_) {
      return const [];
    }
    final vars = <String>{};
    void walk(Node n, Set<String> bound) {
      switch (n) {
        case Var(name: final name):
          if (!bound.contains(name)) vars.add(name);
        case Neg(arg: final a) || Fact(arg: final a):
          walk(a, bound);
        case Bin(left: final l, right: final r):
          walk(l, bound);
          walk(r, bound);
        case Call(name: final f, args: final a):
          if ((f == 'diff' || f == 'int' || f == 'lim' || f == 'sum' || f == 'prod') &&
              a.length >= 2 &&
              a[1] is Var) {
            final bVar = (a[1] as Var).name;
            walk(a[0], {...bound, bVar});
            for (var i = 2; i < a.length; i++) {
              walk(a[i], bound);
            }
          } else {
            for (final arg in a) {
              walk(arg, bound);
            }
          }
        case Num() || Const():
          break;
      }
    }

    walk(node, {});
    return vars.toList();
  }

  CalcResult _run(Node n) {
    if (n is Call) {
      switch (n.name) {
        case 'diff':
          return _diff(n.args);
        case 'int':
          return _int(n.args);
        case 'lim':
          return _lim(n.args);
        case 'sum' || 'prod':
          return _series(n.name, n.args);
        case 'solve':
          return _solve(n.args);
        case 'simplify':
          if (n.args.length != 1) throw CalcError('Argument ERROR');
          final s = symbolic.simplifyNode(n.args[0]) ?? simplify(n.args[0]);
          return CalcResult(toText(s), toLatex(s), exact: true);
        case 'expand':
          if (n.args.length != 1) throw CalcError('Argument ERROR');
          final e = symbolic.expand(n.args[0]);
          if (e == null) throw CalcError('Not supported yet: expand');
          return CalcResult(toText(e), toLatex(e), exact: true);
        case 'factor':
          if (n.args.isEmpty || n.args.length > 2) throw CalcError('Argument ERROR');
          final v = n.args.length == 2 ? _varName(n.args[1]) : 'x';
          final f = symbolic.factor(n.args[0], v);
          if (f == null) throw CalcError('Not supported yet: factor');
          return CalcResult(toText(f), toLatex(f), exact: true);
        case 'taylor':
          if (n.args.length != 4) throw CalcError('Argument ERROR');
          final v = _varName(n.args[1]);
          final ord = evalReal(n.args[3], _rad).round();
          if (ord < 0 || ord > 20) throw CalcError('Argument ERROR');
          final t = symbolic.taylor(n.args[0], v, n.args[2], ord);
          if (t == null) throw CalcError('Not supported yet: taylor');
          return CalcResult(toText(t), toLatex(t), exact: true);
        case 'Pol' || 'Rec':
          return _polRec(n);
      }
    }
    if (_usesComplex(n)) {
      final z = evalComplex(n, _ctx);
      complexAns = z;
      if (z.isReal) ans = z.re;
      if (z.isReal && complexFormat == ComplexFormat.rect) {
        final sc = _scalar(z.re, n);
        return CalcResult(
          sc.text,
          sc.latex,
          value: sc.value,
          complexValue: z,
          exact: sc.exact,
          alternatives: sc.alternatives,
        );
      }
      return formatComplexResult(z);
    }
    final v = evalReal(n, _ctx);
    complexAns = Complex(v);
    return _scalar(v, n);
  }

  CalcResult formatComplexResult(Complex z, {ComplexFormat? overrideFormat}) {
    final fmt = overrideFormat ?? complexFormat;
    final txt = fmt == ComplexFormat.polar
        ? z.toPolarAngle(angle, digits)
        : z.toRect(digits);
    final tex = fmt == ComplexFormat.polar
        ? z.toPolarLatex(angle, digits)
        : z.toRect(digits);
    return CalcResult(
      txt,
      tex,
      value: z.isReal ? z.re : null,
      complexValue: z,
    );
  }

  bool _referencesAns(Node n) => switch (n) {
        Const(name: final c) => c == 'Ans',
        Neg(arg: final a) || Fact(arg: final a) => _referencesAns(a),
        Bin(left: final l, right: final r) => _referencesAns(l) || _referencesAns(r),
        Call(args: final a) => a.any(_referencesAns),
        _ => false,
      };

  bool _usesComplex(Node n) =>
      complexMode ||
      (!complexAns.isReal && _referencesAns(n)) ||
      _hasComplexSyntax(n);

  bool _hasComplexSyntax(Node n) => switch (n) {
        Const(name: final c) => c == 'i',
        Bin(op: final o, left: final l, right: final r) =>
          o == '∠' || _hasComplexSyntax(l) || _hasComplexSyntax(r),
        Neg(arg: final a) || Fact(arg: final a) => _hasComplexSyntax(a),
        Call(name: final f, args: final a) =>
          (f == 'conj' || f == 'arg' || f == 'Re' || f == 'Im') ||
              a.any(_hasComplexSyntax),
        _ => false,
      };

  CalcResult _scalar(double v, [Node? source]) {
    if (format == DisplayFormat.exactIfPossible) {
      final ex = exactForm(v);
      if (ex != null) return CalcResult(ex.text, ex.latex, value: v, exact: true);
    }
    final dec = formatCurrent(v);
    final tex = formatCurrentLatex(v);
    return CalcResult(dec, tex, value: v);
  }

  static String formatWithMode(
    double v, {
    required NumberFormatMode mode,
    required int param,
    int digits = 10,
    bool latex = false,
  }) {
    if (v.isNaN) return 'Math ERROR';
    if (v.isInfinite) return v > 0 ? (latex ? r'\infty' : '∞') : (latex ? r'-\infty' : '-∞');

    String sciStr(double x, int sigFigs, {bool keepZeros = true}) {
      final sf = sigFigs.clamp(1, 10);
      if (x == 0) {
        final z = sf > 1 && keepZeros ? '.${'0' * (sf - 1)}' : '';
        return latex ? '0$z\\times 10^{0}' : '0$z×10^0';
      }
      var exp = (math.log(x.abs()) / math.ln10).floor();
      var mant = x / math.pow(10, exp);
      var mantStr = mant.toStringAsFixed(sf - 1);
      if (double.parse(mantStr).abs() >= 10.0) {
        mant /= 10.0;
        exp += 1;
        mantStr = mant.toStringAsFixed(sf - 1);
      }
      if (!keepZeros && mantStr.contains('.')) {
        mantStr = mantStr.replaceFirst(RegExp(r'\.?0+$'), '');
      }
      return latex ? '$mantStr\\times 10^{$exp}' : '$mantStr×10^$exp';
    }

    switch (mode) {
      case NumberFormatMode.fix:
        final n = param.clamp(0, 9);
        if (v.abs() >= 1e10) return sciStr(v, digits, keepZeros: false);
        final thresh = 0.5 * math.pow(10, -n);
        final clean = v.abs() < thresh ? 0.0 : v;
        return clean.toStringAsFixed(n);
      case NumberFormatMode.sci:
        return sciStr(v, param.clamp(1, 10), keepZeros: true);
      case NumberFormatMode.norm1:
        final r = double.parse(v.toStringAsPrecision(digits));
        if (r == 0) return '0';
        if (r == r.roundToDouble() && r.abs() < 1e10 && r.abs() >= 1e-2) {
          return r.toInt().toString();
        }
        if (r.abs() >= 1e10 || r.abs() < 1e-2) {
          return sciStr(r, digits, keepZeros: false);
        }
        return r.toString();
      case NumberFormatMode.norm2:
        final raw = formatNumber(v, digits);
        if (!latex) return raw;
        return raw.replaceAllMapped(
          RegExp(r'×10\^(-?\d+)'),
          (m) => '\\times 10^{${m.group(1)}}',
        );
    }
  }

  static String formatNumber(double v, int digits) {
    if (v.isNaN) return 'Math ERROR';
    if (v.isInfinite) return v > 0 ? '∞' : '-∞';
    final r = double.parse(v.toStringAsPrecision(digits));
    if (r == r.roundToDouble() && r.abs() < 1e10) return r.toInt().toString();
    if (r.abs() >= 1e10 || (r != 0 && r.abs() < 1e-9)) {
      final s = r.toStringAsExponential(digits - 1);
      final m = RegExp(r'^(-?[\d.]+?)0*e([+-]\d+)$').firstMatch(s);
      if (m != null) {
        var mant = m.group(1)!;
        if (mant.endsWith('.')) mant = mant.substring(0, mant.length - 1);
        return '$mant×10^${int.parse(m.group(2)!)}';
      }
      return s;
    }
    return r.toString();
  }

  // ---- structured operators ----

  String _varName(Node n) {
    if (n is Var) return n.name;
    throw CalcError('Syntax ERROR (variable expected)');
  }

  CalcResult _diff(List<Node> a) {
    if (a.length < 2) throw CalcError('Argument ERROR');
    final v = _varName(a[1]);
    if (a.length == 2) {
      final d = symbolic.derivative(a[0], v);
      if (d == null) throw CalcError('Not supported yet: derivative');
      return CalcResult(toText(d), toLatex(d), exact: true);
    }
    final x0 = evalReal(a[2], _rad);
    // Prefer exact (symbolic then evaluate) for accuracy; fall back to numeric.
    try {
      final d = symbolic.derivative(a[0], v)!;
      return _scalar(evalReal(d, _rad.copyWith({v: x0})));
    } catch (_) {
      return _scalar(derivativeAt(a[0], v, x0, _rad));
    }
  }

  CalcResult _int(List<Node> a) {
    if (a.length != 2 && a.length != 4) throw CalcError('Argument ERROR');
    final v = _varName(a[1]);
    if (a.length == 2) {
      final F = symbolic.integrate(a[0], v);
      if (F == null) throw CalcError('Not supported yet: antiderivative'); // TODO CAS
      return CalcResult('${toText(F)}+C', '${toLatex(F)}+C', exact: true);
    }
    final lo = evalReal(a[2], _rad), hi = evalReal(a[3], _rad);
    // Try exact first (so results show as fractions / pi multiples).
    try {
      final ex = definiteIntegralExact(a[0], v, a[2], a[3], symbolic);
      if (ex != null) {
        final val = evalReal(ex, _rad);
        if (val.isFinite) return _scalar(val);
      }
    } catch (_) {/* fall through to numeric */}
    final val = integrateNumeric(a[0], v, lo, hi, _rad);
    return _scalar(val);
  }

  CalcResult _lim(List<Node> a) {
    if (a.length < 3) throw CalcError('Argument ERROR');
    final v = _varName(a[1]);
    final dir = a.length > 3 ? evalReal(a[3], _rad).sign.toInt() : 0;
    if (dir == 0) {
      final symLim = symbolic.limit(a[0], v, a[2], dir: dir);
      if (symLim != null) {
        try {
          final val = evalReal(symLim, _rad);
          if (!val.isNaN) return _scalar(val, symLim);
        } on EvalException {
          // Symbolic parameter limit (e.g. contains free symbol)
          return CalcResult(toText(symLim), toLatex(symLim), exact: true);
        }
      }
    }
    final at = evalReal(a[2], _rad);
    final r = limitNumeric(a[0], v, at, _rad, dir: dir);
    if (r.isNaN) throw CalcError('Limit does not exist (or could not be determined)');
    return _scalar(r);
  }

  CalcResult _series(String kind, List<Node> a) {
    if (a.length != 4) throw CalcError('Argument ERROR');
    final v = _varName(a[1]);
    final lo = evalReal(a[2], _ctx).round(), hi = evalReal(a[3], _ctx).round();
    if (hi - lo > 5000000) throw CalcError('Too many terms');
    final r = kind == 'sum' ? sumSeries(a[0], v, lo, hi, _ctx) : prodSeries(a[0], v, lo, hi, _ctx);
    return _scalar(r);
  }

  CalcResult _solve(List<Node> a) {
    final v = a.length > 1 ? _varName(a[1]) : 'x';
    // Check if there are free symbolic parameters besides v.
    if (_hasExtraVars(a[0], v)) {
      final symRoots = symbolic.solveSymbolic(a[0], v);
      if (symRoots == null || symRoots.isEmpty) {
        throw CalcError('Not supported yet: symbolic solve');
      }
      final strs = symRoots.map((r) => '$v=${toText(r)}').toList();
      final texs = symRoots.map((r) => '$v=${toLatex(r)}').toList();
      return CalcResult(strs.join(',  '), texs.join(r',\;'), exact: true, alternatives: strs);
    }
    final poly = polyCoefficients(simplify(a[0]), v);
    if (poly != null && poly.length > 1) {
      final roots = polyRoots(poly);
      final strs = <String>[];
      for (final z in roots) {
        strs.add('$v=${z.isReal ? formatNumber(z.re, digits) : z.toRect(digits)}');
      }
      return CalcResult(strs.join(',  '), strs.join(r',\;'), value: roots.isNotEmpty && roots.first.isReal ? roots.first.re : null, alternatives: strs);
    }
    final guess = a.length > 2 ? evalReal(a[2], _ctx) : null;
    final roots = solveNumeric(a[0], v, _ctx, guess: guess);
    if (roots.isEmpty) throw CalcError('No solution found in [-100, 100]');
    final strs = roots.map((r) => '$v=${formatNumber(r, digits)}').toList();
    return CalcResult(strs.join(',  '), strs.join(r',\;'), value: roots.first, alternatives: strs);
  }

  bool _hasExtraVars(Node n, String v) => switch (n) {
        Var(name: final x) => x != v && !memory.containsKey(x),
        Neg(arg: final a) || Fact(arg: final a) => _hasExtraVars(a, v),
        Bin(left: final l, right: final r) => _hasExtraVars(l, v) || _hasExtraVars(r, v),
        Call(args: final a) => a.any((arg) => _hasExtraVars(arg, v)),
        _ => false,
      };

  CalcResult _polRec(Call n) {
    final x = evalReal(n.args[0], _ctx), y = evalReal(n.args[1], _ctx);
    if (n.name == 'Pol') {
      final r = math.sqrt(x * x + y * y);
      final t = math.atan2(y, x);
      final th = switch (angle) { AngleMode.deg => t * 180 / math.pi, AngleMode.rad => t, AngleMode.gra => t * 200 / math.pi };
      return CalcResult('r=${formatNumber(r, digits)}, θ=${formatNumber(th, digits)}', 'r=${formatNumber(r, digits)},\\theta=${formatNumber(th, digits)}');
    }
    final t = switch (angle) { AngleMode.deg => y * math.pi / 180, AngleMode.rad => y, AngleMode.gra => y * math.pi / 200 };
    final px = x * math.cos(t), py = x * math.sin(t);
    return CalcResult('x=${formatNumber(px, digits)}, y=${formatNumber(py, digits)}', 'x=${formatNumber(px, digits)},y=${formatNumber(py, digits)}');
  }

  /// Natural-display LaTeX for the *input* expression while typing.
  /// Returns null if it does not parse yet (UI should show plain text).
  String? previewLatex(String input) {
    try {
      return toLatex(parseExpression(input));
    } catch (_) {
      return null;
    }
  }

  /// Compile a function f(x) for graphing. Returns null on syntax errors.
  double? Function(double)? compileFunction(String src, {String variable = 'x'}) {
    try {
      final node = parseExpression(src);
      final base = _ctx;
      return (double x) {
        try {
          final y = evalReal(node, base.copyWith({variable: x}));
          return y.isFinite ? y : null;
        } on EvalException {
          return null;
        }
      };
    } catch (_) {
      return null;
    }
  }
}
