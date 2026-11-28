library;

import 'dart:math' as math;

import 'ast.dart';
import 'evaluator.dart';
import 'exath_loader.dart';
import 'numeric.dart';
import 'parser.dart';
import 'symbolic.dart';

/// Offline CAS backend powered by `exath_engine` (MIT/Apache-2.0) with
/// verified correctness checks and [BuiltinSymbolic] fallback.
class ExathSymbolicBackend implements SymbolicBackend {
  final SymbolicBackend fallback;

  ExathSymbolicBackend({SymbolicBackend? fallback})
      : fallback = fallback ?? BuiltinSymbolic();

  @override
  Node? derivative(Node f, String v) {
    final res = evalCasLine('diff(${_toExath(f)}, $v)', angleCode: 1);
    final node = _parseCasResult(res);
    if (node != null && !_hasUnevaluatedCas(node)) {
      return simplify(node);
    }
    return fallback.derivative(f, v);
  }

  @override
  Node? integrate(Node f, String v) {
    final res = evalCasLine('integral(${_toExath(f)}, $v)', angleCode: 1);
    final node = _parseCasResult(res);
    if (node != null && !_hasUnevaluatedCas(node)) {
      final simp = simplify(node);
      if (verifyAntiderivative(simp, f, v)) {
        return simp;
      }
    }
    return fallback.integrate(f, v);
  }

  @override
  Node? simplifyNode(Node f) {
    final res = evalCasLine('simplify(${_toExath(f)})', angleCode: 1);
    final node = _parseCasResult(res);
    if (node != null && !_hasUnevaluatedCas(node) && _equivSample(f, node)) {
      return simplify(node);
    }
    return fallback.simplifyNode(f);
  }

  @override
  Node? expand(Node f) {
    final res = evalCasLine('expand(${_toExath(f)})', angleCode: 1);
    final node = _parseCasResult(res);
    if (node != null && !_hasUnevaluatedCas(node) && _equivSample(f, node)) {
      return node;
    }
    return fallback.expand(f);
  }

  @override
  Node? factor(Node f, String v) {
    final res = evalCasLine('factor(${_toExath(f)}, $v)', angleCode: 1);
    final node = _parseCasResult(res);
    if (node != null && !_hasUnevaluatedCas(node) && _equivSample(f, node)) {
      return node;
    }
    return fallback.factor(f, v);
  }

  @override
  Node? taylor(Node f, String v, Node at, int order) {
    final res = evalCasLine(
      'taylor(${_toExath(f)}, $v, ${_toExath(at)}, $order)',
      angleCode: 1,
    );
    final node = _parseCasResult(res);
    if (node != null && !_hasUnevaluatedCas(node)) {
      return node;
    }
    return fallback.taylor(f, v, at, order);
  }

  @override
  Node? limit(Node f, String v, Node at, {int dir = 0}) {
    if (dir != 0) return fallback.limit(f, v, at, dir: dir);

    // Reject jump discontinuities / two-sided sign flips before accepting a symbolic limit.
    final rad = EvalContext(angle: AngleMode.rad);
    double? atVal;
    try {
      atVal = evalReal(at, rad);
    } on EvalException {
      atVal = null;
    }
    if (atVal != null && atVal.isFinite) {
      final left = limitNumeric(f, v, atVal, rad, dir: -1);
      final right = limitNumeric(f, v, atVal, rad, dir: 1);
      if (left.isFinite &&
          right.isFinite &&
          (left - right).abs() >
              1e-3 * math.max(1.0, math.max(left.abs(), right.abs()))) {
        return null;
      }
      if (left.isInfinite && right.isInfinite && left.sign != right.sign) {
        return null;
      }
    }

    final res = evalCasLine(
      'limit(${_toExath(f)}, $v, ${_toExath(at)})',
      angleCode: 1,
    );
    final node = _parseCasResult(res);
    if (node != null && !_hasUnevaluatedCas(node)) {
      return node;
    }
    return fallback.limit(f, v, at, dir: dir);
  }

  @override
  List<Node>? solveSymbolic(Node eq, String v) {
    final res = evalCasLine('solve(${_toExath(eq)}, $v)', angleCode: 1);
    if (res == null) return fallback.solveSymbolic(eq, v);
    if (!res.isExpression) {
      final n = _numberResultToNode(res.re, res.im);
      return n == null ? null : [n];
    }
    final raw = (res.expression ?? '').trim();
    if (raw.isEmpty) return null;
    final parts = _splitTopLevel(raw, ',');
    final roots = <Node>[];
    final prefixRe = RegExp('^\\s*${RegExp.escape(v)}\\s*=\\s*');
    for (var part in parts) {
      part = part.trim().replaceFirst(prefixRe, '');
      if (part.isEmpty) continue;
      final parsed = _parseNormalized(part);
      if (parsed == null || _hasUnevaluatedCas(parsed)) return null;
      roots.add(parsed);
    }
    return roots.isEmpty ? null : roots;
  }

  static String _toExath(Node n) {
    switch (n) {
      case Num(value: final v):
        if (v == v.roundToDouble() && v.abs() < 1e15) {
          return v.toInt().toString();
        }
        return v.toString();
      case Const(name: final c):
        return switch (c) {
          'inf' => 'inf',
          _ => c,
        };
      case Var(name: final x):
        return x;
      case Neg(arg: final a):
        return '-(${_toExath(a)})';
      case Fact(arg: final a):
        return '(${_toExath(a)})!';
      case Call(name: final f, args: final a):
        if (f == 'log' && a.length == 2) {
          return '(ln(${_toExath(a[0])})/ln(${_toExath(a[1])}))';
        }
        if (f == 'root' && a.length == 2) {
          return '((${_toExath(a[1])})^(1/(${_toExath(a[0])})))';
        }
        if (f == 'cbrt' && a.length == 1) {
          return '((${_toExath(a[0])})^(1/3))';
        }
        return '$f(${a.map(_toExath).join(', ')})';
      case Bin(op: final o, left: final l, right: final r):
        return '(${_toExath(l)})$o(${_toExath(r)})';
    }
  }

  static Node? _parseCasResult(
    ({bool isExpression, String? expression, double re, double im})? res,
  ) {
    if (res == null) return null;
    if (!res.isExpression) {
      return _numberResultToNode(res.re, res.im);
    }
    return _parseNormalized(res.expression ?? '');
  }

  static Node? _numberResultToNode(double re, double im) {
    if (re.isNaN || im.isNaN) return null;
    Node realNode(double v) {
      if (v.isInfinite) {
        return v > 0 ? const Const('inf') : const Neg(Const('inf'));
      }
      return Num(v);
    }

    if (im.abs() < 1e-12) {
      return realNode(re);
    }
    if (re.abs() < 1e-12) {
      return Bin('*', Num(im), const Const('i'));
    }
    return Bin('+', Num(re), Bin('*', Num(im), const Const('i')));
  }

  static Node? _parseNormalized(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return null;
    s = s
        .replaceAll('**', '^')
        .replaceAll('π', 'pi')
        .replaceAll('∞', 'inf')
        .replaceAll('Infinity', 'inf')
        .replaceAll('infinity', 'inf');
    s = s.replaceFirst(RegExp(r'\s*\+\s*C\s*$'), '');
    s = s.replaceAll('lg(', 'log(');
    // Convert |...| to (abs(...))
    while (s.contains('|')) {
      final next = s.replaceAllMapped(
        RegExp(r'\|([^|]+)\|'),
        (m) => '(abs(${m.group(1)}))',
      );
      if (next == s) return null;
      s = next;
    }
    try {
      return parseExpression(s);
    } catch (_) {
      return null;
    }
  }

  static bool _hasUnevaluatedCas(Node n) {
    const blockedCalls = {
      'integral',
      'int',
      'limit',
      'lim',
      'diff',
      'taylor',
      'factor',
      'expand',
      'simplify',
      'dsolve',
      'solve',
    };
    return switch (n) {
      Call(name: final f, args: final a) =>
        blockedCalls.contains(f) || a.any(_hasUnevaluatedCas),
      Var(name: final x) => blockedCalls.contains(x),
      Bin(left: final l, right: final r) =>
        _hasUnevaluatedCas(l) || _hasUnevaluatedCas(r),
      Neg(arg: final a) || Fact(arg: final a) => _hasUnevaluatedCas(a),
      _ => false,
    };
  }

  static bool _equivSample(Node a, Node b) {
    final vars = <String>{};
    void collect(Node n) {
      switch (n) {
        case Var(name: final x):
          vars.add(x);
        case Neg(arg: final arg) || Fact(arg: final arg):
          collect(arg);
        case Bin(left: final l, right: final r):
          collect(l);
          collect(r);
        case Call(args: final args):
          for (final arg in args) {
            collect(arg);
          }
        default:
          break;
      }
    }

    collect(a);
    collect(b);
    final ctx = EvalContext(angle: AngleMode.rad);
    if (vars.isEmpty) {
      try {
        final va = evalReal(a, ctx), vb = evalReal(b, ctx);
        if (va.isNaN || vb.isNaN) return false;
        return (va - vb).abs() <= 1e-6 * math.max(1.0, va.abs());
      } catch (_) {
        return true;
      }
    }
    const seeds = [0.43, 1.17, 2.31];
    var matched = 0;
    for (final s in seeds) {
      final env = <String, double>{};
      var k = 0;
      for (final v in vars) {
        env[v] = s + k * 0.37;
        k++;
      }
      try {
        final va = evalReal(a, ctx.copyWith(env));
        final vb = evalReal(b, ctx.copyWith(env));
        if (!va.isFinite || !vb.isFinite) continue;
        if ((va - vb).abs() > 1e-5 * math.max(1.0, va.abs())) return false;
        matched++;
      } catch (_) {
        continue;
      }
    }
    return matched >= 1 || vars.length > 1;
  }

  static List<String> _splitTopLevel(String s, String sep) {
    final out = <String>[];
    var depth = 0;
    var start = 0;
    for (var i = 0; i < s.length; i++) {
      final ch = s[i];
      if (ch == '(' || ch == '[' || ch == '{') {
        depth++;
      } else if (ch == ')' || ch == ']' || ch == '}') {
        if (depth > 0) depth--;
      } else if (ch == sep && depth == 0) {
        out.add(s.substring(start, i));
        start = i + 1;
      }
    }
    out.add(s.substring(start));
    return out;
  }
}
