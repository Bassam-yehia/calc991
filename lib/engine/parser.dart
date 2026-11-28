/// Tokenizer + recursive-descent parser: String -> [Node].
///
/// Supports: + - * / ^ ! %, implicit multiplication (2x, 2(3), (a)(b), 2pi),
/// unicode operators (× ÷ − √ π), functions, constants and variables.
library;

import 'ast.dart';

class ParseException implements Exception {
  final String message;
  ParseException(this.message);
  @override
  String toString() => 'Syntax ERROR: $message';
}

const knownFunctions = {
  'sin', 'cos', 'tan', 'sec', 'csc', 'cot',
  'asin', 'acos', 'atan', 'asec', 'acsc', 'acot',
  'sinh', 'cosh', 'tanh', 'sech', 'csch', 'coth',
  'asinh', 'acosh', 'atanh', 'asech', 'acsch', 'acoth',
  'ln', 'log', 'exp', 'sqrt', 'cbrt', 'abs',
  'floor', 'ceil', 'round', 'sign', 'nPr', 'nCr', 'gcd', 'lcm', 'mod',
  'root', 'rand', 'randInt', 'Pol', 'Rec', 'arg', 'conj', 'Re', 'Im',
  'dms', 'erf', 'erfc',
  // Calculus / CAS / structured operators: handled by the engine, not eval():
  'diff', 'int', 'lim', 'sum', 'prod', 'solve',
  'simplify', 'expand', 'factor', 'taylor',
};
const knownConstants = {'pi', 'e', 'i', 'Ans', 'inf', 'RanHash'};

class _Tok {
  final String type; // num, id, op, lp, rp, comma
  final String text;
  _Tok(this.type, this.text);
}

List<_Tok> _lex(String src) {
  src = src
      .replaceAll('Ran#', 'RanHash')
      .replaceAll('×', '*')
      .replaceAll('÷', '/')
      .replaceAll('−', '-')
      .replaceAll('π', 'pi')
      .replaceAll('√', 'sqrt')
      .replaceAll('·', '*');
  final out = <_Tok>[];
  var i = 0;
  bool isDigit(String c) => c.compareTo('0') >= 0 && c.compareTo('9') <= 0;
  bool isAlpha(String c) => RegExp(r'[A-Za-z_]').hasMatch(c);
  while (i < src.length) {
    final c = src[i];
    if (c == ' ') {
      i++;
    } else if (isDigit(c) || c == '.') {
      var j = i;
      while (j < src.length && (isDigit(src[j]) || src[j] == '.')) {
        j++;
      }
      // scientific notation 1.2E-3 (only if digits follow)
      if (j < src.length && (src[j] == 'E') && j + 1 < src.length) {
        var k = j + 1;
        if (src[k] == '-' || src[k] == '+') k++;
        if (k < src.length && isDigit(src[k])) {
          while (k < src.length && isDigit(src[k])) {
            k++;
          }
          j = k;
        }
      }
      out.add(_Tok('num', src.substring(i, j)));
      i = j;
    } else if (isAlpha(c)) {
      var j = i;
      while (j < src.length && isAlpha(src[j])) {
        j++;
      }
      final word = src.substring(i, j);
      // Split greedy: known function / constant, else single letters.
      var p = 0;
      while (p < word.length) {
        String? hit;
        for (final f in [...knownFunctions, ...knownConstants]) {
          if (word.startsWith(f, p) && (hit == null || f.length > hit.length)) {
            hit = f;
          }
        }
        if (hit != null && (word.length == hit.length || p > 0 || true)) {
          out.add(_Tok('id', hit));
          p += hit.length;
        } else {
          out.add(_Tok('id', word[p]));
          p++;
        }
      }
      i = j;
    } else if ('+-*/^!%∠°'.contains(c)) {
      out.add(_Tok('op', c));
      i++;
    } else if (c == '(') {
      out.add(_Tok('lp', c));
      i++;
    } else if (c == ')') {
      out.add(_Tok('rp', c));
      i++;
    } else if (c == ',' || c == ';') {
      out.add(_Tok('comma', ','));
      i++;
    } else {
      throw ParseException("unexpected '$c'");
    }
  }
  return out;
}

class _Parser {
  final List<_Tok> t;
  int p = 0;
  _Parser(this.t);

  _Tok? get cur => p < t.length ? t[p] : null;
  bool _isOp(String o) => cur != null && cur!.type == 'op' && cur!.text == o;

  Node parseAll() {
    if (t.isEmpty) throw ParseException('empty expression');
    final n = _sum();
    if (cur != null) throw ParseException("unexpected '${cur!.text}'");
    return n;
  }

  Node _sum() {
    var n = _term();
    while (_isOp('+') || _isOp('-')) {
      final o = t[p++].text;
      n = Bin(o, n, _term());
    }
    return n;
  }

  bool _startsFactor() {
    final c = cur;
    if (c == null) return false;
    return c.type == 'num' || c.type == 'id' || c.type == 'lp';
  }

  Node _term() {
    var n = _unary();
    while (true) {
      if (_isOp('*') || _isOp('/')) {
        final o = t[p++].text;
        n = Bin(o, n, _unary());
      } else if (_startsFactor()) {
        n = Bin('*', n, _unary()); // implicit multiplication
      } else {
        return n;
      }
    }
  }

  Node _unary() {
    if (_isOp('-')) {
      p++;
      return Neg(_unary());
    }
    if (_isOp('+')) {
      p++;
      return _unary();
    }
    return _polar();
  }

  Node _polar() {
    final base = _power();
    if (_isOp('∠')) {
      p++;
      final ang = _isOp('-')
          ? (() {
              p++;
              return Neg(_power());
            })()
          : _power();
      return Bin('∠', base, ang);
    }
    return base;
  }

  Node _power() {
    final base = _postfix();
    if (_isOp('^')) {
      p++;
      // right associative, allows unary minus in exponent
      final exp = _isOp('-') ? (() { p++; return Neg(_power()); })() : _power();
      return Bin('^', base, exp);
    }
    return base;
  }

  Node _postfix() {
    var n = _atom();
    while (true) {
      if (_isOp('!')) {
        p++;
        n = Fact(n);
      } else if (_isOp('%')) {
        p++;
        n = Bin('/', n, const Num(100));
      } else if (_isOp('°')) {
        p++;
        final parts = <Node>[n];
        if (cur?.type == 'num') {
          final m = double.tryParse(cur!.text);
          if (m != null) {
            p++;
            parts.add(Num(m));
            if (_isOp('°')) p++;
            if (cur?.type == 'num') {
              final s = double.tryParse(cur!.text);
              if (s != null) {
                p++;
                parts.add(Num(s));
                if (_isOp('°')) p++;
              }
            }
          }
        }
        n = Call('dms', parts);
      } else {
        return n;
      }
    }
  }

  Node _atom() {
    final c = cur;
    if (c == null) throw ParseException('unexpected end');
    switch (c.type) {
      case 'num':
        p++;
        final v = double.tryParse(c.text);
        if (v == null) throw ParseException('bad number ${c.text}');
        return Num(v);
      case 'lp':
        p++;
        final n = _sum();
        _expect('rp');
        return n;
      case 'id':
        p++;
        if (knownFunctions.contains(c.text)) {
          // sqrt 2 / sin x style without parentheses is not supported;
          // require '(' like the Casio display does, except 0-arg rand.
          if (cur?.type != 'lp') {
            if (c.text == 'rand') return const Call('rand', []);
            final arg = _power();
            return Call(c.text, [arg]);
          }
          p++;
          if (cur?.type == 'rp') {
            p++;
            return Call(c.text, const []);
          }
          final args = <Node>[_sum()];
          while (cur?.type == 'comma') {
            p++;
            args.add(_sum());
          }
          _expect('rp');
          return Call(c.text, args);
        }
        if (knownConstants.contains(c.text)) return Const(c.text);
        return Var(c.text);
    }
    throw ParseException("unexpected '${c.text}'");
  }

  void _expect(String type) {
    if (cur?.type != type) {
      throw ParseException(type == 'rp' ? "missing ')'" : 'unexpected token');
    }
    p++;
  }
}

/// Append missing closing parentheses when trailing '(' remain open on '='.
String autoCloseParentheses(String src) {
  var balance = 0;
  for (var i = 0; i < src.length; i++) {
    final ch = src[i];
    if (ch == '(') {
      balance++;
    } else if (ch == ')') {
      balance--;
    }
  }
  if (balance > 0) return '$src${')' * balance}';
  return src;
}

Node parseExpression(String src) => _Parser(_lex(src)).parseAll();
