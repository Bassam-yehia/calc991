import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../engine/calculator_engine.dart';
import '../../engine/units.dart';
import '../../state/calculator_state.dart';

class UnitsScreen extends StatefulWidget {
  const UnitsScreen({super.key});
  @override
  State<UnitsScreen> createState() => _UnitsScreenState();
}

class _UnitsScreenState extends State<UnitsScreen> {
  String cat = unitCategories.keys.first;
  late String from = unitCategories[cat]!.first.symbol;
  late String to = unitCategories[cat]![1].symbol;
  final value = TextEditingController(text: '1');

  @override
  void dispose() {
    value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final units = unitCategories[cat]!.map((u) => u.symbol).toList();
    double? converted;
    String out;
    try {
      converted = convertUnit(double.parse(value.text.trim()), cat, from, to);
      out = CalculatorEngine.formatNumber(converted, 10);
    } catch (_) {
      out = '';
    }

    DropdownButton<String> dd(
      Key key,
      String v,
      List<String> items,
      ValueChanged<String> on,
    ) =>
        DropdownButton<String>(
          key: key,
          value: v,
          items: [
            for (final i in items) DropdownMenuItem(value: i, child: Text(i)),
          ],
          onChanged: (x) => on(x!),
        );

    return Scaffold(
      appBar: AppBar(title: Text('Unit Conversion ($totalUnitCount)')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            dd(
              const ValueKey('unit_cat'),
              cat,
              unitCategories.keys.toList(),
              (c) => setState(() {
                cat = c;
                from = unitCategories[c]!.first.symbol;
                to = unitCategories[c]!.length > 1 ? unitCategories[c]![1].symbol : from;
              }),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('unit_value'),
              controller: value,
              keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
              decoration: const InputDecoration(
                labelText: 'Value',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: dd(const ValueKey('unit_from'), from, units, (v) => setState(() => from = v)),
                ),
                IconButton(
                  tooltip: 'Swap units',
                  icon: const Icon(Icons.swap_horiz),
                  onPressed: () => setState(() {
                    final tmp = from;
                    from = to;
                    to = tmp;
                  }),
                ),
                Expanded(
                  child: dd(const ValueKey('unit_to'), to, units, (v) => setState(() => to = v)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SelectableText(
                    '$out $to',
                    key: const ValueKey('unit_output'),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                ),
                if (converted != null && converted.isFinite)
                  FilledButton.tonal(
                    key: const ValueKey('unit_insert'),
                    onPressed: () {
                      context.read<CalculatorState>().insertNumericValue(converted!);
                      if (Navigator.canPop(context)) Navigator.pop(context);
                    },
                    child: const Text('Insert'),
                  ),
              ],
            ),
            const Divider(height: 24),
            Expanded(
              child: ListView(
                children: [
                  for (final u in units)
                    Builder(builder: (_) {
                      String vStr;
                      try {
                        vStr = CalculatorEngine.formatNumber(
                          convertUnit(double.parse(value.text.trim()), cat, from, u),
                          8,
                        );
                      } catch (_) {
                        vStr = '—';
                      }
                      return ListTile(
                        dense: true,
                        title: Text(u),
                        trailing: Text(vStr, style: const TextStyle(fontFamily: 'monospace')),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
