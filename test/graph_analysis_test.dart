import 'dart:math' as math;

import 'package:calc991/engine/calculator_engine.dart';
import 'package:calc991/engine/evaluator.dart';
import 'package:calc991/engine/graph_analysis.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('findGraphRoots handles sign crossings and tangent-touch roots', () {
    final sinRoots = findGraphRoots('sin(x)', -4, 4);
    expect(sinRoots.length, 3);
    expect(sinRoots[0].x, closeTo(-math.pi, 1e-6));
    expect(sinRoots[1].x, closeTo(0, 1e-6));
    expect(sinRoots[2].x, closeTo(math.pi, 1e-6));

    final touchRoots = findGraphRoots('(x-2)^2', 0, 5);
    expect(touchRoots.length, 1);
    expect(touchRoots[0].x, closeTo(2, 1e-5));
  });

  test('findGraphExtrema finds local min/max and rejects inflection points', () {
    final ex = findGraphExtrema('sin(x)', -4, 4);
    expect(ex.length, 2);
    expect(ex[0].isMax, isFalse);
    expect(ex[0].x, closeTo(-math.pi / 2, 1e-5));
    expect(ex[0].y, closeTo(-1, 1e-6));
    expect(ex[1].isMax, isTrue);
    expect(ex[1].x, closeTo(math.pi / 2, 1e-5));
    expect(ex[1].y, closeTo(1, 1e-6));

    // x^3 has an inflection point at 0, not a local extremum
    expect(findGraphExtrema('x^3', -2, 2), isEmpty);
  });

  test('findGraphIntersections finds exact intersections', () {
    final pts = findGraphIntersections('x^2', 'x+2', -5, 5);
    expect(pts.length, 2);
    expect(pts[0].x, closeTo(-1, 1e-6));
    expect(pts[0].y, closeTo(1, 1e-6));
    expect(pts[1].x, closeTo(2, 1e-6));
    expect(pts[1].y, closeTo(4, 1e-6));
  });

  test('computeTangentLine & computeGraphArea match analytical ground truth', () {
    final t = computeTangentLine('x^3', 2);
    expect(t, isNotNull);
    expect(t!.y0, closeTo(8, 1e-9));
    expect(t.slope, closeTo(12, 1e-6));
    expect(t.intercept, closeTo(-16, 1e-6));

    final a = computeGraphArea('sin(x)', 0, math.pi);
    expect(a, isNotNull);
    expect(a!.integral, closeTo(2, 1e-8));
    expect(a.samples.length, greaterThan(50));
  });

  test('generateFunctionTable evaluates f(x), g(x), and handles poles', () {
    final rows = generateFunctionTable(
      '1/x',
      gExpr: 'x^2',
      start: -1,
      end: 1,
      step: 1,
    );
    expect(rows.length, 3);
    expect(rows[0].fx, closeTo(-1, 1e-9));
    expect(rows[1].x, 0);
    expect(rows[1].fx, isNull); // 1/0 undefined
    expect(rows[1].gx, closeTo(0, 1e-9));
    expect(rows[2].fx, closeTo(1, 1e-9));

    expect(
      () => generateFunctionTable('x', start: 0, end: 2000, step: 1),
      throwsA(isA<CalcError>()),
    );
    expect(
      () => generateFunctionTable('sin(x)',
          start: 90, end: 90, step: 1, angle: AngleMode.deg).first.fx,
      isNotNull,
    );
  });
}
