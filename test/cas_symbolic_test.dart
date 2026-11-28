import 'dart:math' as math;

import 'package:calc991/engine/calculator_engine.dart';
import 'package:calc991/engine/evaluator.dart';
import 'package:calc991/engine/exath_loader.dart';
import 'package:calc991/engine/numeric.dart';
import 'package:calc991/engine/parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final e = CalculatorEngine();
  final rad = EvalContext(angle: AngleMode.rad);

  void expectExprEquivalent(String actualExpr, String expectedExpr,
      {List<double> points = const [0.37, 0.83, 1.41, 2.13]}) {
    final actualNode = parseExpression(actualExpr);
    final expectedNode = parseExpression(expectedExpr);
    var checked = 0;
    for (final x in points) {
      try {
        final a = evalReal(actualNode, rad.copyWith({'x': x}));
        final b = evalReal(expectedNode, rad.copyWith({'x': x}));
        if (!a.isFinite || !b.isFinite) continue;
        expect(a, closeTo(b, 1e-6 * math.max(1.0, b.abs())),
            reason: 'Mismatch at x=$x: $actualExpr vs $expectedExpr');
        checked++;
      } on EvalException {
        continue;
      }
    }
    expect(checked, greaterThanOrEqualTo(2),
        reason: 'Too few valid test points for $actualExpr vs $expectedExpr');
  }

  void expectAntiderivativeCorrect(String integrand, {List<double>? points}) {
    final res = e.evaluate('int($integrand, x)');
    expect(res.text.endsWith('+C'), isTrue,
        reason: 'Expected +C in ${res.text}');
    final antiText = res.text.substring(0, res.text.length - 2);
    final antiNode = parseExpression(antiText);
    final fNode = parseExpression(integrand);
    final pts = points ?? const [-1.7, -0.8, -0.35, 0.27, 0.65, 1.25, 2.1, 3.4];
    var checked = 0;
    for (final x in pts) {
      try {
        final fx = evalReal(fNode, rad.copyWith({'x': x}));
        if (!fx.isFinite) continue;
        final dF = derivativeAt(antiNode, 'x', x, rad);
        if (!dF.isFinite) continue;
        expect(dF, closeTo(fx, 1e-4 * math.max(1.0, fx.abs())),
            reason: 'd/dx($antiText) != $integrand at x=$x');
        checked++;
      } on EvalException {
        continue;
      }
    }
    expect(checked, greaterThanOrEqualTo(3),
        reason: 'Insufficient valid check points for $integrand -> $antiText');
  }

  test('exath_engine native library loads in test environment', () {
    expect(isExathAvailable, isTrue);
  });

  group('symbolic derivatives (Wolfram ground truth)', () {
    final cases = <String, String>{
      'x^3': '3*x^2',
      'sin(x^2)': '2*x*cos(x^2)',
      'exp(3*x)*cos(2*x)': '3*exp(3*x)*cos(2*x)-2*exp(3*x)*sin(2*x)',
      'ln(x^2+1)': '2*x/(x^2+1)',
      'tan(x)': '1/cos(x)^2',
      'sec(x)': 'sec(x)*tan(x)',
      'csc(x)': '-csc(x)*cot(x)',
      'cot(x)': '-1/sin(x)^2',
      'asin(x)': '1/sqrt(1-x^2)',
      'atan(2*x)': '2/(1+4*x^2)',
      'sinh(x^2)': '2*x*cosh(x^2)',
      'x^x': 'x^x*(ln(x)+1)',
    };
    for (final entry in cases.entries) {
      test('diff(${entry.key}, x)', () {
        final r = e.evaluate('diff(${entry.key}, x)');
        expectExprEquivalent(r.text, entry.value,
            points: const [0.21, 0.43, 0.71, 0.89]);
      });
    }
  });

  group('symbolic indefinite integrals (Wolfram ground truth)', () {
    final integrands = <String>[
      // Polynomials & rational linear
      'x^4 - 3*x^2 + 5',
      '1/(2*x+3)',
      // U-substitution
      '2*x*cos(x^2)',
      'x*exp(x^2)',
      'sin(x)*cos(x)',
      'x/(x^2+1)',
      'exp(sin(x))*cos(x)',
      'ln(x)/x',
      // Integration by parts
      'x*exp(x)',
      'x^2*exp(x)',
      'x*sin(x)',
      'x*cos(x)',
      'ln(x)',
      'x*ln(x)',
      'atan(x)',
      // Partial fractions
      '1/(x^2-1)',
      '1/(x^2-5*x+6)',
      '1/(x^2+4)',
      // Trig & trig powers
      'sin(3*x)',
      'cos(2*x+1)',
      'tan(x)',
      'sec(x)^2',
      'sin(x)^2',
      'cos(x)^2',
      'tan(x)^2',
      // Inverse-trig / radical forms
      '1/sqrt(4-x^2)',
      '1/sqrt(x^2+9)',
      'sqrt(9-x^2)',
    ];
    for (final f in integrands) {
      test('int($f, x)', () {
        expectAntiderivativeCorrect(f);
      });
    }
  });

  group('definite integrals (exact & numeric)', () {
    test('exact and numeric definite integrals', () {
      expect(e.evaluate('int(x^2, x, 0, 3)').text, '9');
      expect(e.evaluate('int(sin(x), x, 0, pi)').text, '2');
      expect(e.evaluate('int(x*exp(x), x, 0, 1)').text, '1');
      expect(e.evaluate('int(1/(1+x^2), x, 0, 1)').value!,
          closeTo(math.pi / 4, 1e-9));
      expect(e.evaluate('int(1/sqrt(1-x^2), x, 0, 0.5)').value!,
          closeTo(math.pi / 6, 1e-8));
    });
  });

  group('symbolic & numeric limits (L-Hopital, infinity, non-existent)', () {
    test('classic limits', () {
      expect(e.evaluate('lim(sin(x)/x, x, 0)').value!, closeTo(1.0, 1e-8));
      expect(e.evaluate('lim((1-cos(x))/x^2, x, 0)').value!,
          closeTo(0.5, 1e-8));
      expect(e.evaluate('lim((exp(x)-1)/x, x, 0)').value!, closeTo(1.0, 1e-8));
      expect(e.evaluate('lim((x^2-4)/(x-2), x, 2)').value!, closeTo(4.0, 1e-8));
      expect(e.evaluate('lim((1+1/x)^x, x, inf)').value!,
          closeTo(math.e, 1e-6));
      expect(e.evaluate('lim((3*x^2+1)/(2*x^2-5), x, inf)').value!,
          closeTo(1.5, 1e-7));
    });

    test('one-sided & non-existent two-sided limits', () {
      expect(e.evaluate('lim(abs(x)/x, x, 0, 1)').value!, closeTo(1.0, 1e-8));
      expect(
          e.evaluate('lim(abs(x)/x, x, 0, -1)').value!, closeTo(-1.0, 1e-8));
      expect(() => e.evaluate('lim(abs(x)/x, x, 0)'), throwsA(isA<CalcError>()));
      expect(() => e.evaluate('lim(1/x, x, 0)'), throwsA(isA<CalcError>()));
    });
  });

  group('algebraic CAS: simplify, expand, factor, taylor, symbolic solve', () {
    test('simplify trig & algebraic identities', () {
      expectExprEquivalent(
          e.evaluate('simplify(sin(x)^2 + cos(x)^2)').text, '1');
      expectExprEquivalent(
          e.evaluate('simplify((x^2-1)/(x-1))').text, 'x+1');
      expectExprEquivalent(
          e.evaluate('simplify(exp(ln(x)))').text, 'x',
          points: const [0.5, 1.5, 2.5, 4.0]);
    });

    test('expand & factor polynomials', () {
      expectExprEquivalent(
          e.evaluate('expand((x+2)*(x-3))').text, 'x^2-x-6');
      expectExprEquivalent(
          e.evaluate('expand((x+1)^3)').text, 'x^3+3*x^2+3*x+1');
      final factored = e.evaluate('factor(x^2-5*x+6, x)');
      expect(factored.text, contains('x'));
      expectExprEquivalent(factored.text, 'x^2-5*x+6');
      final factoredCubic = e.evaluate('factor(x^3-x, x)');
      expectExprEquivalent(factoredCubic.text, 'x^3-x');
    });

    test('taylor series expansion', () {
      final sinT = e.evaluate('taylor(sin(x), x, 0, 5)');
      expectExprEquivalent(sinT.text, 'x - x^3/6 + x^5/120',
          points: const [-0.5, -0.2, 0.2, 0.5]);
      final expT = e.evaluate('taylor(exp(x), x, 0, 4)');
      expectExprEquivalent(expT.text, '1 + x + x^2/2 + x^3/6 + x^4/24',
          points: const [-0.5, 0.0, 0.3, 0.6]);
    });

    test('symbolic solve with parameters', () {
      final r = e.evaluate('solve(a*x+b, x)');
      expect(r.exact, isTrue);
      expect(r.text, contains('x='));
      final n = parseExpression(r.text.replaceFirst('x=', ''));
      expect(evalReal(n, rad.copyWith({'a': 2, 'b': -6})), closeTo(3, 1e-9));

      final q = e.evaluate('a*x^2+b*x+c=0');
      expect(q.exact, isTrue);
      expect(q.alternatives.length, 2);
      final r0 = parseExpression(q.alternatives[0].replaceFirst('x=', ''));
      final r1 = parseExpression(q.alternatives[1].replaceFirst('x=', ''));
      final env = {'a': 1.0, 'b': -5.0, 'c': 6.0};
      final vals = [
        evalReal(r0, rad.copyWith(env)),
        evalReal(r1, rad.copyWith(env)),
      ]..sort();
      expect(vals[0], closeTo(2, 1e-9));
      expect(vals[1], closeTo(3, 1e-9));
    });
  });

  group('unsupported non-elementary integrals return Not supported yet', () {
    for (final bad in ['exp(x^2)', 'sin(x)/x', '1/ln(x)']) {
      test('int($bad, x) throws Not supported yet', () {
        expect(
          () => e.evaluate('int($bad, x)'),
          throwsA(
            predicate<CalcError>(
              (err) => err.message.toLowerCase().contains('not supported yet'),
            ),
          ),
        );
      });
    }
  });
}
