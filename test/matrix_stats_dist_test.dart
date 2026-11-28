import 'package:calc991/engine/matrix.dart';
import 'package:calc991/engine/stats.dart';
import 'package:calc991/ui/tools/distribution_screen.dart';
import 'package:calc991/ui/tools/matrix_screen.dart';
import 'package:calc991/ui/tools/stats_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Matrix eigenvalues (symmetric & complex), rref, LU, QR, rank', () {
    final sym = Matrix([
      [2, 1],
      [1, 2],
    ]);
    final eSym = sym.eigenvalues;
    expect(eSym[0].re, closeTo(1, 1e-9));
    expect(eSym[1].re, closeTo(3, 1e-9));
    expect(sym.trace, closeTo(4, 1e-9));
    expect(sym.rank, 2);

    // Rotation by 90 deg -> eigenvalues +/- i
    final rot = Matrix([
      [0, -1],
      [1, 0],
    ]);
    final eRot = rot.eigenvalues;
    expect(eRot[0].re, closeTo(0, 1e-9));
    expect(eRot[0].im, closeTo(-1, 1e-9));
    expect(eRot[1].im, closeTo(1, 1e-9));

    final rect = Matrix([
      [1, 2, 3],
      [2, 4, 6],
    ]);
    expect(rect.rank, 1);
    final rr = rect.rref;
    expect(rr.at(0, 0), closeTo(1, 1e-9));
    expect(rr.at(1, 0), closeTo(0, 1e-9));

    final lu = sym.lu;
    expect((lu.l * lu.u).determinant, closeTo(sym.determinant, 1e-8));

    final qr = sym.qr;
    expect((qr.q * qr.r).at(0, 1), closeTo(1, 1e-9));
    expect((qr.q.transpose * qr.q).at(0, 0), closeTo(1, 1e-9));
  });

  test('High-precision distributions and weighted regression', () {
    // Ground-truth 10+ digit Normal CDF & inverse normal
    expect(normalCdf(1.959963984540054), closeTo(0.975, 1e-12));
    expect(inverseNormal(0.975), closeTo(1.959963984540054, 1e-10));
    expect(normalCdfRange(-1, 1), closeTo(0.682689492137, 1e-10));

    // Binomial & Poisson ground truth
    expect(binomialPmf(10, 3, 0.5), closeTo(120 / 1024, 1e-12));
    expect(binomialCdf(10, 5, 0.5), closeTo(638 / 1024, 1e-12));
    expect(poissonPmf(3, 2.5), closeTo(0.2137630172, 1e-9));
    expect(poissonCdf(2, 2.0), closeTo(0.6766764162, 1e-9));

    // Quadratic predictX
    final qReg = regress(RegType.quadratic, [0, 1, 2, 3], [0, 1, 4, 9]);
    expect(qReg.predictX(4), closeTo(-2, 1e-6));
    expect(qReg.predictAllX(4).last, closeTo(2, 1e-6));
  });

  testWidgets('MatrixScreen grid editor computes eigenvalues and rref',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MatrixScreen()));
    // Default MatA is [[1,2],[3,4]]; tap Eigen
    await tester.tap(find.text('Eigen'));
    await tester.pump();
    final out = tester.widget<SelectableText>(find.byKey(const ValueKey('mat_output'))).data!;
    expect(out, contains('-0.37228'));
    expect(out, contains('5.37228'));

    await tester.tap(find.text('rref'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('StatsScreen scatter plot and DistributionScreen render cleanly',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: StatsScreen()));
    await tester.tap(find.text('linear'));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('stat_scatter_plot')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('stat_scatter_plot')), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: DistributionScreen()));
    await tester.tap(find.byKey(const ValueKey('dist_compute')));
    await tester.pump();
    final distOut = tester.widget<SelectableText>(find.byKey(const ValueKey('dist_output'))).data!;
    expect(distOut, contains('0.950004'));
    expect(tester.takeException(), isNull);
  });
}
