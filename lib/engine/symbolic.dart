/// Small built-in symbolic engine (pure Dart, offline).
///
/// Implemented: simplify (constant folding + identities), exact derivative of
/// all supported elementary functions, and rule-based antiderivatives
/// (polynomials/linear substitution, standard table, simple integration by
/// parts for x^n * {exp, sin, cos, ln}).
///
/// TODO(cas): For full Risch-style integration, trig substitution, partial
/// fractions, symbolic limits (L'Hopital) and series, either extend this file
/// or plug in a SymEngine FFI backend behind [SymbolicBackend].
library;

import 'dart:math' as math;
import 'ast.dart';
import 'evaluator.dart';
import 'numeric.dart';

/// Abstraction so a stronger CAS (e.g. exath_engine via dart:ffi / WASM) can be swapped in.
abstract class SymbolicBackend {
  Node? derivative(Node f, String v);
  Node? integrate(Node f, String v);
  Node? simplifyNode(Node f) => simplify(f);
  Node? expand(Node f) => null;
  Node? factor(Node f, String v) => null;
  Node? limit(Node f, String v, Node at, {int dir = 0}) => null;
  Node? taylor(Node f, String v, Node at, int order) => null;
  List<Node>? solveSymbolic(Node eq, String v) => null;
}

class BuiltinSymbolic implements SymbolicBackend {
  @override
  Node? derivative(Node f, String v) => simplify(diff(f, v));

  @override
  Node? integrate(Node f, String v) {
    final simp = simplify(f);
    final r = antiderivative(simp, v);
    if (r == null) return null;
    final out = simplify(r);
    return verifyAntiderivative(out, simp, v) ? out : null;
  }

  @override
  Node? simplifyNode(Node f) => simplify(f);

  @override
  Node? expand(Node f) => null;

  @override
  Node? factor(Node f, String v) => null;

  @override
  Node? limit(Node f, String v, Node at, {int dir = 0}) => null;

  @override
  Node? taylor(Node f, String v, Node at, int order) => null;

  @override
  List<Node>? solveSymbolic(Node eq, String v) {
    final coeffs = _symbolicPolyCoeffs(simplify(eq), v);
    if (coeffs == null || coeffs.length < 2) return null;
    if (coeffs.length == 2) {
      final c0 = coeffs[0], c1 = coeffs[1];
      if (isNum(c1, 0)) return null;
      return [simplify(_div(Neg(c0), c1))];
    }
    if (coeffs.length == 3) {
      final c = coeffs[0], b = coeffs[1], a = coeffs[2];
      if (isNum(a, 0)) {
        if (isNum(b, 0)) return null;
        return [simplify(_div(Neg(c), b))];
      }
      final disc = simplify(_sub(_pow(b, const Num(2)), _mul(const Num(4), _mul(a, c))));
      final twoA = simplify(_mul(const Num(2), a));
      final sq = _call('sqrt', disc);
      return [
        simplify(_div(_sub(Neg(b), sq), twoA)),
        simplify(_div(_add(Neg(b), sq), twoA)),
      ];
    }
    return null;
  }

  static List<Node>? _symbolicPolyCoeffs(Node n, String v) {
    if (!dependsOn(n, v)) return [n];
    switch (n) {
      case Var(name: final name):
        return name == v ? [zero, one] : [n];
      case Neg(arg: final a):
        final c = _symbolicPolyCoeffs(a, v);
        return c?.map((e) => simplify(Neg(e))).toList();
      case Bin(op: final o, left: final l, right: final r):
        final a = _symbolicPolyCoeffs(l, v);
        final b = _symbolicPolyCoeffs(r, v);
        if (a == null || b == null) return null;
        switch (o) {
          case '+' || '-':
            final k = math.max(a.length, b.length);
            return [
              for (var i = 0; i < k; i++)
                simplify(Bin(
                  o,
                  i < a.length ? a[i] : zero,
                  i < b.length ? b[i] : zero,
                )),
            ];
          case '*':
            final out = List<Node>.filled(a.length + b.length - 1, zero);
            for (var i = 0; i < a.length; i++) {
              for (var j = 0; j < b.length; j++) {
                out[i + j] = simplify(_add(out[i + j], _mul(a[i], b[j])));
              }
            }
            return out;
          case '/':
            if (b.length != 1 || isNum(b[0], 0)) return null;
            return a.map((e) => simplify(_div(e, b[0]))).toList();
          case '^':
            if (b.length != 1 || b[0] is! Num) return null;
            final p = (b[0] as Num).value;
            if (p < 0 || p != p.roundToDouble() || p > 6) return null;
            var res = <Node>[one];
            for (var k = 0; k < p.toInt(); k++) {
              final out = List<Node>.filled(res.length + a.length - 1, zero);
              for (var i = 0; i < res.length; i++) {
                for (var j = 0; j < a.length; j++) {
                  out[i + j] = simplify(_add(out[i + j], _mul(res[i], a[j])));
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
}

Node _add(Node a, Node b) => Bin('+', a, b);
Node _sub(Node a, Node b) => Bin('-', a, b);
Node _mul(Node a, Node b) => Bin('*', a, b);
Node _div(Node a, Node b) => Bin('/', a, b);
Node _pow(Node a, Node b) => Bin('^', a, b);
Node _call(String f, Node a) => Call(f, [a]);

/// Exact symbolic derivative (unsimplified; run [simplify] afterwards).
Node diff(Node n, String v) {
  if (!dependsOn(n, v)) return zero;
  switch (n) {
    case Num() || Const():
      return zero;
    case Var():
      return one;
    case Neg(arg: final a):
      return Neg(diff(a, v));
    case Fact():
      throw UnsupportedError('derivative of factorial');
    case Bin(op: final o, left: final l, right: final r):
      switch (o) {
        case '+':
          return _add(diff(l, v), diff(r, v));
        case '-':
          return _sub(diff(l, v), diff(r, v));
        case '*':
          return _add(_mul(diff(l, v), r), _mul(l, diff(r, v)));
        case '/':
          return _div(_sub(_mul(diff(l, v), r), _mul(l, diff(r, v))), _pow(r, const Num(2)));
        default: // ^
          if (!dependsOn(r, v)) {
            return _mul(_mul(r, _pow(l, _sub(r, one))), diff(l, v));
          }
          if (!dependsOn(l, v)) {
            return _mul(_mul(n, _call('ln', l)), diff(r, v));
          }
          // d(u^w) = u^w (w' ln u + w u'/u)
          return _mul(
              n, _add(_mul(diff(r, v), _call('ln', l)), _div(_mul(r, diff(l, v)), l)));
      }
    case Call(name: final f, args: final a):
      final u = a[0];
      final du = diff(u, v);
      Node outer;
      switch (f) {
        case 'sin':
          outer = _call('cos', u);
        case 'cos':
          outer = Neg(_call('sin', u));
        case 'tan':
          outer = _div(one, _pow(_call('cos', u), const Num(2)));
        case 'sec':
          outer = _mul(_call('sec', u), _call('tan', u));
        case 'csc':
          outer = Neg(_mul(_call('csc', u), _call('cot', u)));
        case 'cot':
          outer = Neg(_div(one, _pow(_call('sin', u), const Num(2))));
        case 'asin':
          outer = _div(one, _call('sqrt', _sub(one, _pow(u, const Num(2)))));
        case 'acos':
          outer = Neg(_div(one, _call('sqrt', _sub(one, _pow(u, const Num(2))))));
        case 'atan':
          outer = _div(one, _add(one, _pow(u, const Num(2))));
        case 'asec':
          outer = _div(one, _mul(_call('abs', u), _call('sqrt', _sub(_pow(u, const Num(2)), one))));
        case 'acsc':
          outer = Neg(_div(one, _mul(_call('abs', u), _call('sqrt', _sub(_pow(u, const Num(2)), one)))));
        case 'acot':
          outer = Neg(_div(one, _add(one, _pow(u, const Num(2)))));
        case 'sinh':
          outer = _call('cosh', u);
        case 'cosh':
          outer = _call('sinh', u);
        case 'tanh':
          outer = _div(one, _pow(_call('cosh', u), const Num(2)));
        case 'sech':
          outer = Neg(_mul(_call('sech', u), _call('tanh', u)));
        case 'csch':
          outer = Neg(_mul(_call('csch', u), _call('coth', u)));
        case 'coth':
          outer = Neg(_div(one, _pow(_call('sinh', u), const Num(2))));
        case 'asinh':
          outer = _div(one, _call('sqrt', _add(_pow(u, const Num(2)), one)));
        case 'acosh':
          outer = _div(one, _call('sqrt', _sub(_pow(u, const Num(2)), one)));
        case 'atanh':
          outer = _div(one, _sub(one, _pow(u, const Num(2))));
        case 'erf':
          outer = _mul(
            _div(const Num(2), _call('sqrt', const Const('pi'))),
            _call('exp', Neg(_pow(u, const Num(2)))),
          );
        case 'erfc':
          outer = Neg(_mul(
            _div(const Num(2), _call('sqrt', const Const('pi'))),
            _call('exp', Neg(_pow(u, const Num(2)))),
          ));
        case 'exp':
          outer = n;
        case 'ln':
          outer = _div(one, u);
        case 'log':
          if (a.length == 2) {
            return diff(_div(_call('ln', u), _call('ln', a[1])), v);
          }
          outer = _div(one, _mul(u, const Num(math.ln10)));
        case 'sqrt':
          outer = _div(one, _mul(const Num(2), n));
        case 'cbrt':
          outer = _div(one, _mul(const Num(3), _pow(n, const Num(2))));
        case 'abs':
          outer = _call('sign', u);
        default:
          throw UnsupportedError('derivative of $f');
      }
      return _mul(outer, du);
  }
}

/// Constant folding and algebraic identities. Not a canonical form.
Node simplify(Node n) {
  var prev = n;
  for (var i = 0; i < 8; i++) {
    final next = _simp(prev);
    if (nodeEq(next, prev)) return next;
    prev = next;
  }
  return prev;
}

Node _simp(Node n) {
  switch (n) {
    case Num() || Const() || Var():
      return n;
    case Neg(arg: final a):
      final s = _simp(a);
      if (s is Num) return Num(-s.value);
      if (s is Neg) return s.arg;
      return Neg(s);
    case Fact(arg: final a):
      return Fact(_simp(a));
    case Call(name: final f, args: final a):
      final args = a.map(_simp).toList();
      if (args.every((x) => x is Num) && const {'sqrt', 'abs'}.contains(f)) {
        final x = (args[0] as Num).value;
        if (f == 'abs') return Num(x.abs());
        if (x >= 0 && math.sqrt(x) == math.sqrt(x).roundToDouble()) return Num(math.sqrt(x));
      }
      if (f == 'ln' && args[0] is Const && (args[0] as Const).name == 'e') return one;
      if (f == 'ln' && isNum(args[0], 1)) return zero;
      if (f == 'exp' && isNum(args[0], 0)) return one;
      if (f == 'sin' && isNum(args[0], 0)) return zero;
      if (f == 'cos' && isNum(args[0], 0)) return one;
      return Call(f, args);
    case Bin(op: final o, left: final l0, right: final r0):
      final l = _simp(l0), r = _simp(r0);
      if (l is Num && r is Num) {
        switch (o) {
          case '+':
            return Num(l.value + r.value);
          case '-':
            return Num(l.value - r.value);
          case '*':
            return Num(l.value * r.value);
          case '/':
            if (r.value != 0) {
              final q = l.value / r.value;
              // keep exact fractions unevaluated
              if (q == q.roundToDouble()) return Num(q);
              return Bin('/', l, r);
            }
          case '^':
            final p = math.pow(l.value, r.value).toDouble();
            if (!p.isNaN && !p.isInfinite && p == p.roundToDouble()) return Num(p);
        }
      }
      switch (o) {
        case '+':
          if (isNum(l, 0)) return r;
          if (isNum(r, 0)) return l;
          if (nodeEq(l, r)) return _mul(const Num(2), l);
          if (r is Neg) return _sub(l, r.arg);
        case '-':
          if (isNum(r, 0)) return l;
          if (isNum(l, 0)) return Neg(r);
          if (nodeEq(l, r)) return zero;
          if (r is Neg) return _add(l, r.arg);
        case '*':
          if (isNum(l, 0) || isNum(r, 0)) return zero;
          if (isNum(l, 1)) return r;
          if (isNum(r, 1)) return l;
          if (isNum(l, -1)) return Neg(r);
          if (isNum(r, -1)) return Neg(l);
          if (l is Neg) return Neg(_mul(l.arg, r));
          if (r is Neg) return Neg(_mul(l, r.arg));
          if (r is Num && l is! Num) return _mul(r, l); // coefficient first
          if (nodeEq(l, r)) return _pow(l, const Num(2));
          if (l is Num && r is Bin && r.op == '*' && r.left is Num) {
            return _mul(Num(l.value * (r.left as Num).value), r.right);
          }
          if (r is Bin && r.op == '^' && nodeEq(l, r.left)) {
            return _pow(l, _add(r.right, one));
          }
        case '/':
          if (isNum(l, 0)) return zero;
          if (isNum(r, 1)) return l;
          if (nodeEq(l, r)) return one;
          if (l is Neg) return Neg(_div(l.arg, r));
        case '^':
          if (isNum(r, 0)) return one;
          if (isNum(r, 1)) return l;
          if (isNum(l, 1)) return one;
          if (l is Bin && l.op == '^') return _pow(l.left, _mul(l.right, r));
      }
      return Bin(o, l, r);
  }
}

/// Returns d(u)/dv if u is linear in v (a*v+b), as the constant a; else null.
double? _linearCoeff(Node u, String v) {
  final d = simplify(diff(u, v));
  return d is Num ? d.value : null;
}

/// Rule-based antiderivative (no constant of integration). Null if unsupported.
Node? antiderivative(Node f, String v, [int depth = 0]) {
  if (depth > 4) return null;
  if (!dependsOn(f, v)) return _mul(f, Var(v));
  final direct = _antiderivativeDirect(f, v, depth);
  if (direct != null) return direct;
  if (depth == 0) {
    return _uSub(f, v);
  }
  return null;
}

Node? _antiderivativeDirect(Node f, String v, int depth) {
  switch (f) {
    case Var():
      return _div(_pow(f, const Num(2)), const Num(2));
    case Neg(arg: final a):
      final r = antiderivative(a, v, depth + 1);
      return r == null ? null : Neg(r);
    case Bin(op: final o, left: final l, right: final r):
      switch (o) {
        case '+' || '-':
          final a = antiderivative(l, v, depth + 1), b = antiderivative(r, v, depth + 1);
          return a == null || b == null ? null : Bin(o, a, b);
        case '*':
          if (!dependsOn(l, v)) {
            final r2 = antiderivative(r, v, depth + 1);
            return r2 == null ? null : _mul(l, r2);
          }
          if (!dependsOn(r, v)) {
            final l2 = antiderivative(l, v, depth + 1);
            return l2 == null ? null : _mul(r, l2);
          }
          return _trigProduct(l, r, v) ?? _byParts(l, r, v) ?? _byParts(r, l, v);
        case '/':
          if (!dependsOn(r, v)) {
            final l2 = antiderivative(l, v, depth + 1);
            return l2 == null ? null : _div(l2, r);
          }
          if (!dependsOn(l, v)) {
            // c / (a v + b) -> c/a ln|a v + b|
            final a = _linearCoeff(r, v);
            if (a != null && a != 0) {
              return _mul(_div(l, Num(a)), _call('ln', _call('abs', r)));
            }
            // c / (v^2 + k^2) -> c/k atan(v/k)
            if (r is Bin && r.op == '+' && r.right is Num && (r.right as Num).value > 0) {
              final k = math.sqrt((r.right as Num).value);
              if (nodeEq(r.left, _pow(Var(v), const Num(2)))) {
                return _mul(_div(l, Num(k)), _call('atan', _div(Var(v), Num(k))));
              }
            }
            // c / sqrt(...) forms
            if (r is Call && r.name == 'sqrt') {
              final rad = _integrateInvSqrtQuad(l, r.args[0], v);
              if (rad != null) return rad;
            }
            // c / cos(u)^2 -> c/k tan(u) ; c / sin(u)^2 -> -c/k cot(u)
            if (r is Bin && r.op == '^' && isNum(r.right, 2) && r.left is Call) {
              final c = r.left as Call;
              final k = _linearCoeff(c.args[0], v);
              if (k != null && k != 0) {
                if (c.name == 'cos') return _mul(_div(l, Num(k)), _call('tan', c.args[0]));
                if (c.name == 'sin') return Neg(_mul(_div(l, Num(k)), _call('cot', c.args[0])));
              }
            }
          }
          return null;
        case '^':
          if (!dependsOn(r, v)) {
            // Trig power rules for sin^2, cos^2, tan^2, sec^2, csc^2, cot^2
            if (l is Call && r is Num) {
              final trigPow = _integrateTrigPower(l, r.value, v);
              if (trigPow != null) return trigPow;
            }
            final a = _linearCoeff(l, v);
            if (a == null || a == 0) return null;
            if (r is Num && r.value == -1) {
              return _div(_call('ln', _call('abs', l)), Num(a));
            }
            final np1 = _add(r, one);
            return _div(_pow(l, np1), _mul(np1, Num(a)));
          }
          if (!dependsOn(l, v) && l is Const && l.name == 'e') {
            final a = _linearCoeff(r, v);
            if (a != null && a != 0) return _div(f, Num(a));
          }
          if (!dependsOn(l, v)) {
            final a = _linearCoeff(r, v);
            if (a != null && a != 0) return _div(f, _mul(Num(a), _call('ln', l)));
          }
          return null;
      }
      return null;
    case Call(name: final fn, args: final a):
      final u = a[0];
      if (fn == 'sqrt') {
        final sqQuad = _integrateSqrtQuad(u, v);
        if (sqQuad != null) return sqQuad;
        return antiderivative(_pow(u, _div(one, const Num(2))), v, depth + 1);
      }
      final k = _linearCoeff(u, v);
      if (k == null || k == 0) return null;
      Node? base;
      switch (fn) {
        case 'sin':
          base = Neg(_call('cos', u));
        case 'cos':
          base = _call('sin', u);
        case 'tan':
          base = Neg(_call('ln', _call('abs', _call('cos', u))));
        case 'cot':
          base = _call('ln', _call('abs', _call('sin', u)));
        case 'sec':
          base = _call('ln', _call('abs', _add(_call('sec', u), _call('tan', u))));
        case 'csc':
          base = Neg(_call('ln', _call('abs', _add(_call('csc', u), _call('cot', u)))));
        case 'exp':
          base = f;
        case 'sinh':
          base = _call('cosh', u);
        case 'cosh':
          base = _call('sinh', u);
        case 'tanh':
          base = _call('ln', _call('cosh', u));
        case 'ln':
          // int ln(u) = u ln u - u (for u = k v + b)
          base = _sub(_mul(u, _call('ln', u)), u);
        case 'atan':
          base = _sub(_mul(u, _call('atan', u)), _div(_call('ln', _add(one, _pow(u, const Num(2)))), const Num(2)));
        case 'asin':
          base = _add(_mul(u, _call('asin', u)), _call('sqrt', _sub(one, _pow(u, const Num(2)))));
        case 'acos':
          base = _sub(_mul(u, _call('acos', u)), _call('sqrt', _sub(one, _pow(u, const Num(2)))));
        default:
          return null;
      }
      return _div(base, Num(k));
    default:
      return null;
  }
}

Node? _integrateTrigPower(Call c, double p, String v) {
  final u = c.args[0];
  final k = _linearCoeff(u, v);
  if (k == null || k == 0) return null;
  if (p == 2) {
    switch (c.name) {
      case 'sin':
        return _div(_sub(u, _div(_call('sin', _mul(const Num(2), u)), const Num(2))), Num(2 * k));
      case 'cos':
        return _div(_add(u, _div(_call('sin', _mul(const Num(2), u)), const Num(2))), Num(2 * k));
      case 'tan':
        return _div(_sub(_call('tan', u), u), Num(k));
      case 'sec':
        return _div(_call('tan', u), Num(k));
      case 'csc':
        return Neg(_div(_call('cot', u), Num(k)));
      case 'cot':
        return Neg(_div(_add(_call('cot', u), u), Num(k)));
    }
  }
  return null;
}

Node? _trigProduct(Node l, Node r, String v) {
  if (l is Call && r is Call && nodeEq(l.args[0], r.args[0])) {
    final u = l.args[0];
    final k = _linearCoeff(u, v);
    if (k == null || k == 0) return null;
    final names = {l.name, r.name};
    if (names.containsAll({'sec', 'tan'})) return _div(_call('sec', u), Num(k));
    if (names.containsAll({'csc', 'cot'})) return Neg(_div(_call('csc', u), Num(k)));
    if (names.containsAll({'sin', 'cos'})) {
      return _div(_pow(_call('sin', u), const Num(2)), Num(2 * k));
    }
  }
  return null;
}

Node? _integrateInvSqrtQuad(Node numC, Node inside, String v) {
  // Match a^2 - x^2 or x^2 + c or x^2 - c
  if (inside is Bin && inside.op == '-') {
    if (!dependsOn(inside.left, v) && nodeEq(inside.right, _pow(Var(v), const Num(2)))) {
      // c / sqrt(a2 - v^2) -> c * asin(v / sqrt(a2))
      final a = _call('sqrt', inside.left);
      return _mul(numC, _call('asin', _div(Var(v), a)));
    }
    if (nodeEq(inside.left, _pow(Var(v), const Num(2))) && !dependsOn(inside.right, v)) {
      return _mul(numC, _call('ln', _call('abs', _add(Var(v), _call('sqrt', inside)))));
    }
  }
  if (inside is Bin && inside.op == '+') {
    if (nodeEq(inside.left, _pow(Var(v), const Num(2))) && !dependsOn(inside.right, v)) {
      return _mul(numC, _call('ln', _call('abs', _add(Var(v), _call('sqrt', inside)))));
    }
  }
  return null;
}

Node? _integrateSqrtQuad(Node inside, String v) {
  if (inside is Bin &&
      inside.op == '-' &&
      !dependsOn(inside.left, v) &&
      nodeEq(inside.right, _pow(Var(v), const Num(2)))) {
    return _div(
      _add(
        _mul(Var(v), _call('sqrt', inside)),
        _mul(inside.left, _call('asin', _div(Var(v), _call('sqrt', inside.left)))),
      ),
      const Num(2),
    );
  }
  return null;
}

/// General derivative-quotient u-substitution: tries inner subexpressions u(v)
/// and checks whether f / u' simplifies to a function of u alone.
Node? _uSub(Node f, String v) {
  final cands = <Node>[];
  void collect(Node n) {
    if (!dependsOn(n, v)) return;
    switch (n) {
      case Call(args: final a):
        for (final arg in a) {
          if (dependsOn(arg, v) && arg is! Var) cands.add(arg);
          collect(arg);
        }
      case Bin(op: '^', left: final l, right: final r):
        if (dependsOn(l, v) && l is! Var) cands.add(l);
        if (dependsOn(r, v) && r is! Var) cands.add(r);
        collect(l);
        collect(r);
      case Bin(left: final l, right: final r):
        collect(l);
        collect(r);
      case Neg(arg: final a):
        collect(a);
      default:
        break;
    }
  }

  collect(f);
  const uVar = '__u_sub__';
  for (final u in cands) {
    final du = simplify(diff(u, v));
    if (isNum(du, 0)) continue;
    final subbed = _replaceSubexpr(f, u, const Var(uVar));
    final ratio = _cancelFactor(subbed, du, v);
    if (ratio != null && !dependsOn(ratio, v)) {
      final anti = antiderivative(simplify(ratio), uVar, 1);
      if (anti != null) {
        return simplify(substitute(anti, uVar, u));
      }
    }
  }
  return null;
}

Node _replaceSubexpr(Node root, Node target, Node rep) {
  if (nodeEq(root, target)) return rep;
  return switch (root) {
    Num() || Const() || Var() => root,
    Neg(arg: final a) => Neg(_replaceSubexpr(a, target, rep)),
    Fact(arg: final a) => Fact(_replaceSubexpr(a, target, rep)),
    Call(name: final fn, args: final a) =>
      Call(fn, a.map((x) => _replaceSubexpr(x, target, rep)).toList()),
    Bin(op: final o, left: final l, right: final r) =>
      Bin(o, _replaceSubexpr(l, target, rep), _replaceSubexpr(r, target, rep)),
  };
}

Node? _cancelFactor(Node expr, Node du, String v) {
  if (!dependsOn(expr, v)) return _div(expr, du);
  final factors = <Node>[];
  void splitMul(Node n) {
    if (n is Bin && n.op == '*') {
      splitMul(n.left);
      splitMul(n.right);
    } else {
      factors.add(n);
    }
  }

  splitMul(expr);
  for (var i = 0; i < factors.length; i++) {
    final fi = factors[i];
    if (!dependsOn(fi, v)) continue;
    // Check if du / fi or fi / du is a constant independent of v.
    final k = _constRatio(fi, du, v);
    if (k != null) {
      final rest = [
        for (var j = 0; j < factors.length; j++)
          if (j != i) factors[j],
      ];
      Node prod = Num(k);
      for (final r in rest) {
        prod = _mul(prod, r);
      }
      return prod;
    }
  }
  return null;
}

double? _constRatio(Node a, Node b, String v) {
  final rad = EvalContext(angle: AngleMode.rad);
  const pts = [0.37, 0.83, 1.41, 2.17];
  double? ratio;
  for (final x in pts) {
    try {
      final av = evalReal(a, rad.copyWith({v: x}));
      final bv = evalReal(b, rad.copyWith({v: x}));
      if (!av.isFinite || !bv.isFinite || bv.abs() < 1e-12) return null;
      final r = av / bv;
      if (ratio == null) {
        ratio = r;
      } else if ((r - ratio).abs() > 1e-9 * math.max(1.0, ratio.abs())) {
        return null;
      }
    } catch (_) {
      return null;
    }
  }
  return ratio;
}

/// Verify that d/d[v]([F]) == [f] symbolically or across numerical test points.
bool verifyAntiderivative(Node F, Node f, String v) {
  try {
    final df = simplify(diff(F, v));
    if (isNum(simplify(_sub(df, f)), 0)) return true;
  } catch (_) {}

  final extraVars = <String>{};
  void collectVars(Node n) {
    switch (n) {
      case Var(name: final x):
        if (x != v) extraVars.add(x);
      case Neg(arg: final a) || Fact(arg: final a):
        collectVars(a);
      case Bin(left: final l, right: final r):
        collectVars(l);
        collectVars(r);
      case Call(args: final a):
        for (final arg in a) {
          collectVars(arg);
        }
      default:
        break;
    }
  }

  collectVars(f);
  collectVars(F);
  final baseVars = <String, double>{};
  var seed = 1.37;
  for (final ev in extraVars) {
    baseVars[ev] = seed;
    seed += 0.79;
  }
  final ctx = EvalContext(angle: AngleMode.rad, vars: baseVars);
  const pts = [
    -12.3, -5.7, -2.31, -1.37, -0.83, -0.47, -0.21,
    0.11, 0.29, 0.47, 0.73, 0.89, 1.19, 1.87, 2.71, 3.41, 4.13, 6.7, 11.3, 15.9,
  ];
  var checked = 0;
  for (final x in pts) {
    double fx;
    try {
      fx = evalReal(f, ctx.copyWith({v: x}));
      if (!fx.isFinite) continue;
      // Ensure F is defined in a neighborhood of x for stencil evaluation.
      final h = 1e-4 * math.max(1.0, x.abs());
      for (final dx in [-2 * h, -h, 0.0, h, 2 * h]) {
        final fv = evalReal(F, ctx.copyWith({v: x + dx}));
        if (!fv.isFinite) throw EvalException('non-finite');
      }
      final dF = derivativeAt(F, v, x, ctx);
      if (!dF.isFinite) continue;
      final tol = 1e-4 * math.max(1.0, fx.abs());
      if ((dF - fx).abs() > tol) return false;
      checked++;
    } on EvalException {
      continue;
    }
  }
  return checked >= 3;
}

/// Integration by parts for  P(v) * g(v)  where [p] is a polynomial-like power
/// of v and [g] is exp/sin/cos/ln of a linear argument.
Node? _byParts(Node p, Node g, String v, [int depth = 0]) {
  if (depth > 6) return null;
  final dp = simplify(diff(p, v));
  final isPoly = p is Var || (p is Bin && p.op == '^' && p.left is Var && p.right is Num) ||
      (p is Bin && p.op == '*' && !dependsOn(p.left, v) && _isMono(p.right, v));
  if (!isPoly) return null;
  if (g is Call && g.name == 'ln') {
    // u = ln, dv = p
    final pInt = antiderivative(p, v);
    if (pInt == null) return null;
    final rest = antiderivative(simplify(_mul(_div(one, g.args[0]), pInt)), v);
    if (rest == null) return null;
    return _sub(_mul(pInt, g), rest);
  }
  final gInt = antiderivative(g, v);
  if (gInt == null) return null;
  final restInt = dp is Num && dp.value == 0
      ? null
      : (isNum(dp, 0) ? null : _intProduct(dp, gInt, v, depth + 1));
  if (restInt == null) return null;
  return _sub(_mul(p, gInt), restInt);
}

bool _isMono(Node n, String v) =>
    n is Var || (n is Bin && n.op == '^' && n.left is Var && n.right is Num);

Node? _intProduct(Node dp, Node gInt, String v, int depth) {
  final prod = simplify(_mul(dp, gInt));
  final direct = antiderivative(prod, v);
  if (direct != null) return direct;
  return _byParts(dp, gInt, v, depth);
}

/// Definite integral exactly if an antiderivative exists, else null.
Node? definiteIntegralExact(Node f, String v, Node a, Node b, SymbolicBackend be) {
  final F = be.integrate(f, v);
  if (F == null) return null;
  return simplify(_sub(substitute(F, v, b), substitute(F, v, a)));
}
