import 'package:flutter/material.dart';

import '../../engine/base_n.dart';

/// BASE-N converter, arithmetic (+, -, *, /), and 32-bit two's complement bitwise logic.
class BaseScreen extends StatefulWidget {
  const BaseScreen({super.key});
  @override
  State<BaseScreen> createState() => _BaseScreenState();
}

class _BaseScreenState extends State<BaseScreen> {
  final input = TextEditingController(text: '255');
  final operand = TextEditingController(text: '15');
  Radix from = Radix.dec;
  int _activeField = 0; // 0 = A, 1 = B
  int? _lastVal;
  String? _error;

  @override
  void initState() {
    super.initState();
    _convert();
  }

  @override
  void dispose() {
    input.dispose();
    operand.dispose();
    super.dispose();
  }

  TextEditingController get _activeCtrl => _activeField == 0 ? input : operand;

  void _convert() {
    try {
      final txt = input.text.trim();
      _lastVal = txt.isEmpty ? 0 : fromBase(txt, from);
      _error = null;
    } catch (_) {
      _error = 'Syntax ERROR';
    }
    if (mounted) setState(() {});
  }

  void _op(String op) {
    try {
      final a = fromBase(input.text.trim(), from);
      final int res;
      switch (op) {
        case 'NOT':
          res = bNot(a);
        case 'NEG':
          res = bNeg(a);
        default:
          final b = fromBase(operand.text.trim(), from);
          res = switch (op) {
            '+' => bAdd(a, b),
            '−' => bSub(a, b),
            '×' => bMul(a, b),
            '÷' => bDiv(a, b),
            'AND' => bAnd(a, b),
            'OR' => bOr(a, b),
            'XOR' => bXor(a, b),
            _ => bXnor(a, b),
          };
      }
      _lastVal = res;
      _error = null;
    } catch (_) {
      _error = 'Syntax / Math ERROR';
    }
    setState(() {});
  }

  void _tapDigit(String ch) {
    final c = _activeCtrl;
    c.text = c.text + ch;
    c.selection = TextSelection.collapsed(offset: c.text.length);
    if (_activeField == 0) _convert();
    setState(() {});
  }

  void _backspaceDigit() {
    final c = _activeCtrl;
    if (c.text.isNotEmpty) {
      c.text = c.text.substring(0, c.text.length - 1);
      c.selection = TextSelection.collapsed(offset: c.text.length);
      if (_activeField == 0) _convert();
      setState(() {});
    }
  }

  void _clearDigit() {
    _activeCtrl.clear();
    if (_activeField == 0) _convert();
    setState(() {});
  }

  bool _digitAllowed(String ch) {
    final val = int.tryParse(ch, radix: 16);
    if (val != null) return val < from.base;
    return ch == '-' && from == Radix.dec;
  }

  @override
  Widget build(BuildContext context) {
    final displayVal = _lastVal ?? 0;
    const hexKeys = [
      'A', 'B', 'C', 'D', 'E', 'F',
      '7', '8', '9', '4', '5', '6',
      '1', '2', '3', '0', '-',
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Base-N')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SegmentedButton<Radix>(
            segments: [
              for (final r in Radix.values)
                ButtonSegment(value: r, label: Text(r.name.toUpperCase())),
            ],
            selected: {from},
            onSelectionChanged: (s) {
              final next = s.first;
              setState(() {
                try {
                  final v = fromBase(input.text.trim(), from);
                  input.text = toBase(v, next);
                  if (operand.text.trim().isNotEmpty) {
                    final vb = fromBase(operand.text.trim(), from);
                    operand.text = toBase(vb, next);
                  }
                  _lastVal = v;
                  _error = null;
                } catch (_) {
                  // Keep raw text if parse fails
                }
                from = next;
              });
            },
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: _error != null
                ? Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 16))
                : Column(
                    key: const ValueKey('base_readout'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _BaseRow('DEC', toBase(displayVal, Radix.dec)),
                      _BaseRow('HEX', toBase(displayVal, Radix.hex)),
                      _BaseRow('OCT', toBase(displayVal, Radix.oct)),
                      _BaseRow('BIN', formatBinGrouped(displayVal)),
                    ],
                  ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('base_val_a'),
                  controller: input,
                  onTap: () => setState(() => _activeField = 0),
                  onChanged: (_) => _convert(),
                  decoration: InputDecoration(
                    labelText: 'Value A (${from.name.toUpperCase()})',
                    isDense: true,
                    border: const OutlineInputBorder(),
                    filled: _activeField == 0,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  key: const ValueKey('base_val_b'),
                  controller: operand,
                  onTap: () => setState(() => _activeField = 1),
                  decoration: InputDecoration(
                    labelText: 'Value B (${from.name.toUpperCase()})',
                    isDense: true,
                    border: const OutlineInputBorder(),
                    filled: _activeField == 1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final op in ['+', '−', '×', '÷', 'AND', 'OR', 'XOR', 'XNOR', 'NOT', 'NEG'])
                OutlinedButton(
                  key: ValueKey('base_op_$op'),
                  onPressed: () => _op(op),
                  child: Text(op),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final ch in hexKeys)
                SizedBox(
                  width: 50,
                  height: 36,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: _digitAllowed(ch) ? () => _tapDigit(ch) : null,
                    child: Text(ch),
                  ),
                ),
              SizedBox(
                width: 56,
                height: 36,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: _backspaceDigit,
                  child: const Text('⌫'),
                ),
              ),
              SizedBox(
                width: 56,
                height: 36,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: _clearDigit,
                  child: const Text('AC'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BaseRow extends StatelessWidget {
  final String label;
  final String value;
  const _BaseRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 40,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
