import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/calculator_state.dart';

class _CatalogItem {
  final String category;
  final String label;
  final String snippet;
  final String description;
  const _CatalogItem(this.category, this.label, this.snippet, this.description);
}

const _catalogItems = <_CatalogItem>[
  // CAS & Algebra
  _CatalogItem('CAS', 'simplify(', 'simplify(', 'Symbolic simplification'),
  _CatalogItem('CAS', 'expand(', 'expand(', 'Expand algebraic products/powers'),
  _CatalogItem('CAS', 'factor(', 'factor(', 'Factor polynomial in x'),
  _CatalogItem('CAS', 'taylor(f,x,a,n)', 'taylor(', 'Taylor polynomial expansion'),
  _CatalogItem('CAS', 'solve(eq,x)', 'solve(', 'Symbolic / numeric equation solver'),
  // Hyperbolic
  _CatalogItem('Hyperbolic', 'sinh(', 'sinh(', 'Hyperbolic sine'),
  _CatalogItem('Hyperbolic', 'cosh(', 'cosh(', 'Hyperbolic cosine'),
  _CatalogItem('Hyperbolic', 'tanh(', 'tanh(', 'Hyperbolic tangent'),
  _CatalogItem('Hyperbolic', 'asinh(', 'asinh(', 'Inverse hyperbolic sine'),
  _CatalogItem('Hyperbolic', 'acosh(', 'acosh(', 'Inverse hyperbolic cosine'),
  _CatalogItem('Hyperbolic', 'atanh(', 'atanh(', 'Inverse hyperbolic tangent'),
  // Trig & DMS
  _CatalogItem('Trig & DMS', 'sec(', 'sec(', 'Secant 1/cos(x)'),
  _CatalogItem('Trig & DMS', 'csc(', 'csc(', 'Cosecant 1/sin(x)'),
  _CatalogItem('Trig & DMS', 'cot(', 'cot(', 'Cotangent cos(x)/sin(x)'),
  _CatalogItem('Trig & DMS', 'asec(', 'asec(', 'Inverse secant'),
  _CatalogItem('Trig & DMS', 'acsc(', 'acsc(', 'Inverse cosecant'),
  _CatalogItem('Trig & DMS', 'acot(', 'acot(', 'Inverse cotangent'),
  _CatalogItem('Trig & DMS', '° (DMS)', '°', 'Degrees-Minutes-Seconds separator'),
  // Number & Probability
  _CatalogItem('Number & Prob', 'nCr(', 'nCr(', 'Combinations C(n, r)'),
  _CatalogItem('Number & Prob', 'nPr(', 'nPr(', 'Permutations P(n, r)'),
  _CatalogItem('Number & Prob', 'gcd(', 'gcd(', 'Greatest common divisor'),
  _CatalogItem('Number & Prob', 'lcm(', 'lcm(', 'Least common multiple'),
  _CatalogItem('Number & Prob', 'mod(', 'mod(', 'Remainder a mod b'),
  _CatalogItem('Number & Prob', 'abs(', 'abs(', 'Absolute value |x|'),
  _CatalogItem('Number & Prob', 'floor(', 'floor(', 'Floor integer <= x'),
  _CatalogItem('Number & Prob', 'ceil(', 'ceil(', 'Ceiling integer >= x'),
  _CatalogItem('Number & Prob', 'round(', 'round(', 'Round to nearest integer'),
  _CatalogItem('Number & Prob', 'Ran#', 'Ran#', 'Uniform random [0, 1)'),
  _CatalogItem('Number & Prob', 'RanInt(a,b)', 'randInt(', 'Random integer in [a, b]'),
  // Complex
  _CatalogItem('Complex', 'Pol(x,y)', 'Pol(', 'Cartesian to polar (r, θ)'),
  _CatalogItem('Complex', 'Rec(r,θ)', 'Rec(', 'Polar to Cartesian (x, y)'),
  _CatalogItem('Complex', 'arg(', 'arg(', 'Complex argument angle'),
  _CatalogItem('Complex', 'conj(', 'conj(', 'Complex conjugate'),
  _CatalogItem('Complex', 'Re(', 'Re(', 'Real part of complex number'),
  _CatalogItem('Complex', 'Im(', 'Im(', 'Imaginary part of complex number'),
];

Future<void> showOptnSheet(
  BuildContext context, {
  String initialCategory = 'All',
}) {
  const categories = [
    'All',
    'CAS',
    'Hyperbolic',
    'Trig & DMS',
    'Number & Prob',
    'Complex',
  ];
  var selected = initialCategory;

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetCtx) => StatefulBuilder(
      builder: (sheetCtx, setSheetState) {
        final items = selected == 'All'
            ? _catalogItems
            : _catalogItems.where((i) => i.category == selected).toList();
        return DraggableScrollableSheet(
          initialChildSize: 0.62,
          minChildSize: 0.4,
          maxChildSize: 0.85,
          expand: false,
          builder: (_, scrollCtrl) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'OPTN · Math & CAS Catalog',
                  style: Theme.of(sheetCtx).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    for (final c in categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(c),
                          selected: selected == c,
                          onSelected: (_) => setSheetState(() => selected = c),
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(height: 12),
              Expanded(
                child: ListView.builder(
                  controller: scrollCtrl,
                  itemCount: items.length,
                  itemBuilder: (_, idx) {
                    final item = items[idx];
                    return ListTile(
                      dense: true,
                      title: Text(
                        item.label,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(item.description),
                      trailing: Text(
                        item.category,
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(sheetCtx).hintColor,
                        ),
                      ),
                      onTap: () {
                        context.read<CalculatorState>().insertSnippet(item.snippet);
                        Navigator.pop(sheetCtx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
