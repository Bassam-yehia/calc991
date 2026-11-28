import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/calculator_engine.dart';
import '../engine/evaluator.dart';
import '../state/calculator_state.dart';

Future<void> showSetupSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => Consumer<CalculatorState>(
      builder: (ctx, state, _) {
        final mode = state.numberFormatMode;
        final param = state.numberFormatParam;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SETUP', style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: 12),
              const Text('Angle Unit', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              SegmentedButton<AngleMode>(
                segments: const [
                  ButtonSegment(value: AngleMode.deg, label: Text('DEG')),
                  ButtonSegment(value: AngleMode.rad, label: Text('RAD')),
                  ButtonSegment(value: AngleMode.gra, label: Text('GRA')),
                ],
                selected: {state.angle},
                onSelectionChanged: (s) => state.setAngle(s.first),
              ),
              const SizedBox(height: 14),
              const Text('Number Format', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SegmentedButton<NumberFormatMode>(
                  segments: const [
                    ButtonSegment(value: NumberFormatMode.norm1, label: Text('Norm1')),
                    ButtonSegment(value: NumberFormatMode.norm2, label: Text('Norm2')),
                    ButtonSegment(value: NumberFormatMode.fix, label: Text('Fix')),
                    ButtonSegment(value: NumberFormatMode.sci, label: Text('Sci')),
                  ],
                  selected: {mode},
                  onSelectionChanged: (s) {
                    final next = s.first;
                    final defaultParam = next == NumberFormatMode.fix ? 2 : 3;
                    state.setNumberFormat(next, param: defaultParam);
                  },
                ),
              ),
              if (mode == NumberFormatMode.fix || mode == NumberFormatMode.sci) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        mode == NumberFormatMode.fix
                            ? 'Decimal places (0–9): $param'
                            : 'Significant digits (1–10): $param',
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('setup_param_dec'),
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: () {
                        final minV = mode == NumberFormatMode.fix ? 0 : 1;
                        if (param > minV) state.setNumberFormat(mode, param: param - 1);
                      },
                    ),
                    IconButton(
                      key: const ValueKey('setup_param_inc'),
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: () {
                        final maxV = mode == NumberFormatMode.fix ? 9 : 10;
                        if (param < maxV) state.setNumberFormat(mode, param: param + 1);
                      },
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              const Text('Result Display & Complex', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: SegmentedButton<DisplayFormat>(
                      segments: const [
                        ButtonSegment(value: DisplayFormat.exactIfPossible, label: Text('Exact')),
                        ButtonSegment(value: DisplayFormat.decimal, label: Text('Decimal')),
                      ],
                      selected: {state.format},
                      onSelectionChanged: (s) => state.setDisplayFormat(s.first),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: SegmentedButton<ComplexFormat>(
                      segments: const [
                        ButtonSegment(value: ComplexFormat.rect, label: Text('a+bi')),
                        ButtonSegment(value: ComplexFormat.polar, label: Text('r∠θ')),
                      ],
                      selected: {state.complexFormat},
                      onSelectionChanged: (s) => state.setComplexFormat(s.first),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}
