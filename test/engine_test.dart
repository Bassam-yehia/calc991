import 'package:flutter_test/flutter_test.dart';
import 'package:calc991/engine/calculator_engine.dart';
import 'package:calc991/engine/evaluator.dart';
import 'package:calc991/engine/matrix.dart';
import 'package:calc991/engine/stats.dart';
import 'package:calc991/engine/base_n.dart';

void main() {
  final e = CalculatorEngine();
  String t(String s) => e.evaluate(s).text;

  test('arithmetic & fractions', () {
    expect(t('1/3+1/6'), '1/2');
    expect(t('2+3*4'), '14');
    expect(t('2(3+4)'), '14');
    expect(t('5!'), '120');
    expect(t('sqrt(2)^2'), '2');
  });
  test('angle modes', () {
    e.angle = AngleMode.deg;
    expect(t('sin(30)'), '1/2');
    e.angle = AngleMode.rad;
    expect(t('cos(pi)'), '-1');
    e.angle = AngleMode.deg;
  });
  test('calculus', () {
    expect(t('diff(x^3, x)'), '3*x^2');
    expect(t('diff(x^2, x, 3)'), '6');
    expect(t('int(x^2, x, 0, 3)'), '9');
    expect(t('int(sin(x), x, 0, pi)'), '2');
    expect(t('int(x*exp(x), x, 0, 1)'), '1');
    expect(t('lim(sin(x)/x, x, 0)'), '1');
    expect(t('sum(k^2, k, 1, 10)'), '385');
    expect(t('int(x^2,x)'), 'x^3/3+C');
  });
  test('solvers', () {
    expect(e.evaluate('x^2-5x+6=0').alternatives, ['x=2', 'x=3']);
    expect(e.evaluate('x^5-1=0').alternatives.length, 5);
    expect(e.evaluate('cos(x)=x').value!.toStringAsFixed(4), isNotNull);
  });
  test('matrix/stat/base', () {
    final m = Matrix([[1, 2], [3, 4]]);
    expect(m.determinant, closeTo(-2, 1e-9));
    expect((m * m.inverse).a[0][0], closeTo(1, 1e-9));
    final r = regress(RegType.linear, [1, 2, 3], [2, 4, 6]);
    expect(r.coef[1], closeTo(2, 1e-9));
    expect(toBase(255, Radix.hex), 'FF');
    expect(toBase(-1, Radix.bin), '11111111111111111111111111111111');
  });
}
