/// Expression tree shared by parser, evaluator, symbolic engine and the
/// natural-display (LaTeX) renderer.
library;

import 'dart:math' as math;

sealed class Node {
  const Node();
}

class Num extends Node {
  final double value;
  const Num(this.value);
}

/// Named constant such as pi, e, i.
class Const extends Node {
  final String name;
  const Const(this.name);
}

class Var extends Node {
  final String name;
  const Var(this.name);
}

/// Binary operation: + - * / ^
class Bin extends Node {
  final String op;
  final Node left, right;
  const Bin(this.op, this.left, this.right);
}

class Neg extends Node {
  final Node arg;
  const Neg(this.arg);
}

/// Function call, e.g. sin(x), log(x, base), nCr(n, r).
class Call extends Node {
  final String name;
  final List<Node> args;
  const Call(this.name, this.args);
}

/// Postfix factorial.
class Fact extends Node {
  final Node arg;
  const Fact(this.arg);
}

const Node zero = Num(0);
const Node one = Num(1);

bool isNum(Node n, [double? v]) => n is Num && (v == null || n.value == v);

/// Structural equality.
bool nodeEq(Node a, Node b) {
  if (a is Num && b is Num) return a.value == b.value;
  if (a is Const && b is Const) return a.name == b.name;
  if (a is Var && b is Var) return a.name == b.name;
  if (a is Neg && b is Neg) return nodeEq(a.arg, b.arg);
  if (a is Fact && b is Fact) return nodeEq(a.arg, b.arg);
  if (a is Bin && b is Bin) {
    return a.op == b.op && nodeEq(a.left, b.left) && nodeEq(a.right, b.right);
  }
  if (a is Call && b is Call) {
    if (a.name != b.name || a.args.length != b.args.length) return false;
    for (var i = 0; i < a.args.length; i++) {
      if (!nodeEq(a.args[i], b.args[i])) return false;
    }
    return true;
  }
  return false;
}

/// True if [n] contains variable [v].
bool dependsOn(Node n, String v) => switch (n) {
      Num() || Const() => false,
      Var(name: final x) => x == v,
      Bin(left: final l, right: final r) => dependsOn(l, v) || dependsOn(r, v),
      Neg(arg: final a) => dependsOn(a, v),
      Fact(arg: final a) => dependsOn(a, v),
      Call(args: final a) => a.any((x) => dependsOn(x, v)),
    };

/// Substitute variable [v] with [rep].
Node substitute(Node n, String v, Node rep) => switch (n) {
      Num() || Const() => n,
      Var(name: final x) => x == v ? rep : n,
      Bin(op: final o, left: final l, right: final r) =>
        Bin(o, substitute(l, v, rep), substitute(r, v, rep)),
      Neg(arg: final a) => Neg(substitute(a, v, rep)),
      Fact(arg: final a) => Fact(substitute(a, v, rep)),
      Call(name: final f, args: final a) =>
        Call(f, a.map((x) => substitute(x, v, rep)).toList()),
    };

String _fmt(double d) {
  if (d == d.roundToDouble() && d.abs() < 1e15) return d.toInt().toString();
  return d.toString();
}

/// Plain-text rendering (re-parseable).
String toText(Node n, [int parentPrec = 0]) {
  switch (n) {
    case Num(value: final v):
      return _fmt(v);
    case Const(name: final c):
      return c == 'RanHash' ? 'Ran#' : c;
    case Var(name: final x):
      return x;
    case Neg(arg: final a):
      final s = '-${toText(a, 4)}';
      return parentPrec > 2 ? '($s)' : s;
    case Fact(arg: final a):
      return '${toText(a, 6)}!';
    case Call(name: final f, args: final a):
      return '$f(${a.map((e) => toText(e)).join(', ')})';
    case Bin(op: final o, left: final l, right: final r):
      final p = _prec(o);
      final s = o == '^'
          ? '${toText(l, p + 1)}^${toText(r, p)}'
          : '${toText(l, p)}$o${toText(r, p + 1)}';
      return p < parentPrec ? '($s)' : s;
  }
}

int _prec(String op) => switch (op) { '+' || '-' => 1, '*' || '/' => 3, '∠' => 4, _ => 5 };

/// LaTeX rendering used for the natural textbook display.
String toLatex(Node n, [int parentPrec = 0]) {
  switch (n) {
    case Num(value: final v):
      return _fmt(v);
    case Const(name: final c):
      return switch (c) {
        'pi' => r'\pi',
        'inf' => r'\infty',
        'RanHash' => r'\mathrm{Ran\#}',
        _ => c,
      };
    case Var(name: final x):
      return x;
    case Neg(arg: final a):
      final s = '-${toLatex(a, 4)}';
      return parentPrec > 2 ? '($s)' : s;
    case Fact(arg: final a):
      return '${toLatex(a, 6)}!';
    case Call(name: final f, args: final a):
      switch (f) {
        case 'sqrt':
          return '\\sqrt{${toLatex(a[0])}}';
        case 'cbrt':
          return '\\sqrt[3]{${toLatex(a[0])}}';
        case 'abs':
          return '\\left|${toLatex(a[0])}\\right|';
        case 'ln':
          return '\\ln\\left(${toLatex(a[0])}\\right)';
        case 'exp':
          return 'e^{${toLatex(a[0])}}';
        case 'sin' || 'cos' || 'tan' || 'sec' || 'csc' || 'cot' || 'sinh' || 'cosh' || 'tanh' || 'coth':
          return '\\$f\\left(${toLatex(a[0])}\\right)';
        case 'sech' || 'csch' || 'asinh' || 'acosh' || 'atanh' || 'asech' || 'acsch' || 'acoth' || 'erf' || 'erfc':
          return '\\operatorname{$f}\\left(${toLatex(a[0])}\\right)';
        case 'asin':
          return '\\sin^{-1}\\left(${toLatex(a[0])}\\right)';
        case 'acos':
          return '\\cos^{-1}\\left(${toLatex(a[0])}\\right)';
        case 'atan':
          return '\\tan^{-1}\\left(${toLatex(a[0])}\\right)';
        case 'asec':
          return '\\sec^{-1}\\left(${toLatex(a[0])}\\right)';
        case 'acsc':
          return '\\csc^{-1}\\left(${toLatex(a[0])}\\right)';
        case 'acot':
          return '\\cot^{-1}\\left(${toLatex(a[0])}\\right)';
        case 'log':
          return a.length == 2
              ? '\\log_{${toLatex(a[1])}}\\left(${toLatex(a[0])}\\right)'
              : '\\log\\left(${toLatex(a[0])}\\right)';
        case 'dms':
          if (a.length == 1) return '${toLatex(a[0])}^\\circ ';
          if (a.length == 2) return '${toLatex(a[0])}^\\circ ${toLatex(a[1])}\'';
          if (a.length >= 3) {
            return '${toLatex(a[0])}^\\circ ${toLatex(a[1])}\'${toLatex(a[2])}\'\'';
          }
          return '0^\\circ ';
        default:
          return '\\mathrm{$f}\\left(${a.map((e) => toLatex(e)).join(',')}\\right)';
      }
    case Bin(op: final o, left: final l, right: final r):
      switch (o) {
        case '/':
          return '\\frac{${toLatex(l)}}{${toLatex(r)}}';
        case '^':
          return '${toLatex(l, 6)}^{${toLatex(r)}}';
        case '*':
          final s = '${toLatex(l, 3)}\\cdot ${toLatex(r, 4)}';
          return 3 < parentPrec ? '($s)' : s;
        case '∠':
          final s = '${toLatex(l, 4)}\\angle ${toLatex(r, 4)}';
          return 4 < parentPrec ? '($s)' : s;
        default:
          final s = '${toLatex(l, 1)}$o${toLatex(r, 2)}';
          return 1 < parentPrec ? '($s)' : s;
      }
  }
}

double gammaFn(double x) {
  if (x < 0.5) return math.pi / (math.sin(math.pi * x) * gammaFn(1 - x));
  x -= 1;
  const g = 7;
  const c = [
    0.99999999999980993, 676.5203681218851, -1259.1392167224028,
    771.32342877765313, -176.61502916214059, 12.507343278686905,
    -0.13857109526572012, 9.9843695780195716e-6, 1.5056327351493116e-7
  ];
  var a = c[0];
  final t = x + g + 0.5;
  for (var i = 1; i < g + 2; i++) {
    a += c[i] / (x + i);
  }
  return math.sqrt(2 * math.pi) * math.pow(t, x + 0.5) * math.exp(-t) * a;
}
