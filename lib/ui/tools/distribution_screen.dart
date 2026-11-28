import 'package:flutter/material.dart';

import '../../engine/calculator_engine.dart';
import '../../engine/stats.dart';

enum DistKind {
  normalPd('Normal PD'),
  normalCd('Normal CD'),
  invNormal('Inverse Normal'),
  binomialPd('Binomial PD'),
  binomialCd('Binomial CD'),
  poissonPd('Poisson PD'),
  poissonCd('Poisson CD');

  final String label;
  const DistKind(this.label);
}

/// DISTRIBUTION mode: Normal PD/CD, Inverse Normal, Binomial PD/CD, Poisson PD/CD.
class DistributionScreen extends StatefulWidget {
  const DistributionScreen({super.key});

  @override
  State<DistributionScreen> createState() => _DistributionScreenState();
}

class _DistributionScreenState extends State<DistributionScreen> {
  DistKind kind = DistKind.normalCd;
  final xCtrl = TextEditingController(text: '1.96');
  final loCtrl = TextEditingController(text: '-1.96');
  final hiCtrl = TextEditingController(text: '1.96');
  final muCtrl = TextEditingController(text: '0');
  final sigmaCtrl = TextEditingController(text: '1');
  final areaCtrl = TextEditingController(text: '0.975');
  final nCtrl = TextEditingController(text: '10');
  final pCtrl = TextEditingController(text: '0.5');
  final lambdaCtrl = TextEditingController(text: '3');

  String output = '';

  @override
  void dispose() {
    xCtrl.dispose();
    loCtrl.dispose();
    hiCtrl.dispose();
    muCtrl.dispose();
    sigmaCtrl.dispose();
    areaCtrl.dispose();
    nCtrl.dispose();
    pCtrl.dispose();
    lambdaCtrl.dispose();
    super.dispose();
  }

  void _compute() {
    try {
      String f(double v) => CalculatorEngine.formatNumber(v, 10);
      switch (kind) {
        case DistKind.normalPd:
          final x = double.parse(xCtrl.text.trim());
          final mu = double.parse(muCtrl.text.trim());
          final sigma = double.parse(sigmaCtrl.text.trim());
          if (sigma <= 0) throw ArgumentError('sigma <= 0');
          output = 'p = ${f(normalPdf(x, mu, sigma))}';
        case DistKind.normalCd:
          final lo = double.parse(loCtrl.text.trim());
          final hi = double.parse(hiCtrl.text.trim());
          final mu = double.parse(muCtrl.text.trim());
          final sigma = double.parse(sigmaCtrl.text.trim());
          if (sigma <= 0) throw ArgumentError('sigma <= 0');
          output = 'P($lo ≤ X ≤ $hi) = ${f(normalCdfRange(lo, hi, mu, sigma))}';
        case DistKind.invNormal:
          final area = double.parse(areaCtrl.text.trim());
          final mu = double.parse(muCtrl.text.trim());
          final sigma = double.parse(sigmaCtrl.text.trim());
          if (sigma <= 0 || area <= 0 || area >= 1) {
            throw ArgumentError('0 < area < 1, sigma > 0');
          }
          output = 'xInv = ${f(inverseNormal(area, mu, sigma))}';
        case DistKind.binomialPd:
          final k = int.parse(xCtrl.text.trim());
          final n = int.parse(nCtrl.text.trim());
          final p = double.parse(pCtrl.text.trim());
          output = 'P(X = $k) = ${f(binomialPmf(n, k, p))}';
        case DistKind.binomialCd:
          final k = int.parse(xCtrl.text.trim());
          final n = int.parse(nCtrl.text.trim());
          final p = double.parse(pCtrl.text.trim());
          output = 'P(X ≤ $k) = ${f(binomialCdf(n, k, p))}';
        case DistKind.poissonPd:
          final k = int.parse(xCtrl.text.trim());
          final lam = double.parse(lambdaCtrl.text.trim());
          output = 'P(X = $k) = ${f(poissonPmf(k, lam))}';
        case DistKind.poissonCd:
          final k = int.parse(xCtrl.text.trim());
          final lam = double.parse(lambdaCtrl.text.trim());
          output = 'P(X ≤ $k) = ${f(poissonCdf(k, lam))}';
      }
    } catch (_) {
      output = 'Math ERROR';
    }
    setState(() {});
  }

  Widget _numField(TextEditingController c, String label, String keyName) => TextField(
        key: ValueKey(keyName),
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
        decoration: InputDecoration(labelText: label, isDense: true),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Distributions')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final d in DistKind.values)
                ChoiceChip(
                  label: Text(d.label),
                  selected: kind == d,
                  onSelected: (_) => setState(() {
                    kind = d;
                    output = '';
                  }),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (kind == DistKind.normalPd) ...[
            _numField(xCtrl, 'x', 'dist_x'),
            _numField(muCtrl, 'μ (mean)', 'dist_mu'),
            _numField(sigmaCtrl, 'σ (std dev)', 'dist_sigma'),
          ] else if (kind == DistKind.normalCd) ...[
            _numField(loCtrl, 'Lower', 'dist_lo'),
            _numField(hiCtrl, 'Upper', 'dist_hi'),
            _numField(muCtrl, 'μ (mean)', 'dist_mu'),
            _numField(sigmaCtrl, 'σ (std dev)', 'dist_sigma'),
          ] else if (kind == DistKind.invNormal) ...[
            _numField(areaCtrl, 'Area (0 < p < 1)', 'dist_area'),
            _numField(muCtrl, 'μ (mean)', 'dist_mu'),
            _numField(sigmaCtrl, 'σ (std dev)', 'dist_sigma'),
          ] else if (kind == DistKind.binomialPd || kind == DistKind.binomialCd) ...[
            _numField(xCtrl, 'x (integer)', 'dist_x'),
            _numField(nCtrl, 'N (trials)', 'dist_n'),
            _numField(pCtrl, 'p (0..1)', 'dist_p'),
          ] else ...[
            _numField(xCtrl, 'x (integer)', 'dist_x'),
            _numField(lambdaCtrl, 'λ (mean rate)', 'dist_lambda'),
          ],
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('dist_compute'),
            onPressed: _compute,
            child: const Text('Calculate'),
          ),
          const SizedBox(height: 16),
          SelectableText(
            output,
            key: const ValueKey('dist_output'),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 18),
          ),
        ],
      ),
    );
  }
}
