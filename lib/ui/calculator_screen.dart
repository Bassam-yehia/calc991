import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../engine/calculator_engine.dart';
import '../engine/graph_sampler.dart';
import '../state/calculator_state.dart';
import 'graph_screen.dart';
import 'history_screen.dart';
import 'keypad.dart';
import 'mode_sheet.dart';
import 'setup_sheet.dart';
import 'tools_screen.dart';
import 'widgets/math_text.dart';

Future<void> showCalcDialog(BuildContext context) async {
  final s = context.read<CalculatorState>();
  final vars = s.engine.extractVariables(s.expression);
  final varList = vars.isEmpty ? ['x'] : vars;
  final ctrls = {
    for (final v in varList)
      v: TextEditingController(
        text: CalculatorEngine.formatNumber(s.engine.memory[v] ?? 0, 10),
      ),
  };

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('CALC · Evaluate Variables'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final v in varList)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextField(
                  key: ValueKey('calc_var_$v'),
                  controller: ctrls[v],
                  keyboardType:
                      const TextInputType.numberWithOptions(signed: true, decimal: true),
                  decoration: InputDecoration(
                    labelText: '$v =',
                    isDense: true,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          key: const ValueKey('calc_confirm'),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Evaluate'),
        ),
      ],
    ),
  );

  if (confirmed == true) {
    final map = <String, double>{};
    for (final e in ctrls.entries) {
      final parsed = double.tryParse(e.value.text.trim());
      if (parsed != null) map[e.key] = parsed;
    }
    s.evaluateWithVars(map);
  }
  for (final c in ctrls.values) {
    c.dispose();
  }
}

Future<void> showSolveDialog(BuildContext context) async {
  final s = context.read<CalculatorState>();
  final vars = s.engine.extractVariables(s.expression);
  final targetVar = vars.isEmpty ? 'x' : vars.first;
  final varCtrl = TextEditingController(text: targetVar);
  final guessCtrl = TextEditingController(text: '1');

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('SOLVE Equation'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('solve_var'),
            controller: varCtrl,
            decoration: const InputDecoration(
              labelText: 'Solve for variable',
              isDense: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('solve_guess'),
            controller: guessCtrl,
            keyboardType:
                const TextInputType.numberWithOptions(signed: true, decimal: true),
            decoration: const InputDecoration(
              labelText: 'Initial guess (optional)',
              isDense: true,
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          key: const ValueKey('solve_confirm'),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Solve'),
        ),
      ],
    ),
  );

  if (confirmed == true) {
    final v = varCtrl.text.trim().isEmpty ? 'x' : varCtrl.text.trim();
    final g = double.tryParse(guessCtrl.text.trim());
    s.solveFor(v, guess: g);
  }
  varCtrl.dispose();
  guessCtrl.dispose();
}

class CalculatorScreen extends StatelessWidget {
  const CalculatorScreen({super.key});

  KeyEventResult _handleHardwareKey(CalculatorState s, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      s.dispatchAction('left');
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      s.dispatchAction('right');
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      s.dispatchAction('up');
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      s.dispatchAction('down');
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.backspace) {
      s.dispatchAction('del');
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      s.dispatchAction('ac');
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      s.dispatchAction('eq');
      return KeyEventResult.handled;
    }
    final ch = event.character;
    if (ch != null && ch.length == 1) {
      if (ch == '=') {
        s.dispatchAction('eq');
        return KeyEventResult.handled;
      }
      if (ch == '/') {
        s.insertSnippet('frac(');
        return KeyEventResult.handled;
      }
      if (RegExp(r'^[0-9+\-*^().,A-Za-z!%]$').hasMatch(ch)) {
        s.insertSnippet(ch);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<CalculatorState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final lcdBg = isDark ? const Color(0xFF151E1A) : const Color(0xFFD9E4D5);
    final lcdBorder = isDark ? const Color(0xFF2D3F36) : const Color(0xFFAAB8A5);
    final lcdInk = isDark ? const Color(0xFFE6F3EB) : const Color(0xFF142117);
    final preview = s.previewResult;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 44,
        title: const Text('Calc 991', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            tooltip: 'Mode',
            icon: const Icon(Icons.grid_view),
            onPressed: () => showModeSheet(context),
          ),
          IconButton(
            tooltip: 'Setup',
            icon: const Icon(Icons.tune),
            onPressed: () => showSetupSheet(context),
          ),
          IconButton(
            tooltip: 'Graph',
            icon: const Icon(Icons.show_chart),
            onPressed: () {
              final expr = s.expression.trim();
              final fn = expr.isNotEmpty && expr.contains('x')
                  ? s.engine.compileFunction(expr)
                  : null;
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => GraphScreen(
                    initialGraphs: fn != null
                        ? [GraphDef(GraphKind.cartesian, expr)]
                        : null,
                  ),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Tools',
            icon: const Icon(Icons.apps),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const ToolsScreen())),
          ),
          IconButton(
            tooltip: 'History',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const HistoryScreen())),
          ),
        ],
      ),
      body: Focus(
        autofocus: true,
        onKeyEvent: (_, event) => _handleHardwareKey(s, event),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                flex: 28,
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                  padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                  decoration: BoxDecoration(
                    color: lcdBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: lcdBorder, width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Hardware-style LCD top indicator strip
                      Row(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  if (s.shift)
                                    _LcdBadge('S', Colors.amber.shade800, Colors.white),
                                  if (s.alpha)
                                    _LcdBadge('A', Colors.red.shade700, Colors.white),
                                  if (s.stoPending)
                                    _LcdBadge('STO', Colors.teal.shade700, Colors.white),
                                  if (s.rclPending)
                                    _LcdBadge('RCL', Colors.blue.shade700, Colors.white),
                                  if ((s.engine.memory['M'] ?? 0) != 0)
                                    _LcdBadge('M', lcdInk.withValues(alpha: 0.16), lcdInk),
                                  _LcdBadge(
                                    s.mode.name.toUpperCase(),
                                    lcdInk.withValues(alpha: 0.12),
                                    lcdInk,
                                  ),
                                  _LcdBadge(
                                    s.angle.name.toUpperCase(),
                                    lcdInk.withValues(alpha: 0.12),
                                    lcdInk,
                                  ),
                                  _LcdBadge(
                                    s.formatBadge,
                                    lcdInk.withValues(alpha: 0.12),
                                    lcdInk,
                                  ),
                                  _LcdBadge(
                                    s.format == DisplayFormat.exactIfPossible
                                        ? 'MATH'
                                        : 'DEC',
                                    lcdInk.withValues(alpha: 0.12),
                                    lcdInk,
                                  ),
                                  if (s.complexFormat == ComplexFormat.polar)
                                    _LcdBadge(
                                      'r∠θ',
                                      lcdInk.withValues(alpha: 0.12),
                                      lcdInk,
                                    ),
                                ],
                              ),
                            ),
                          ),
                          if (s.result != null)
                            InkWell(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: s.result!.text));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Copied result'),
                                    duration: Duration(milliseconds: 900),
                                  ),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.only(left: 4),
                                child: Icon(Icons.copy, size: 15, color: lcdInk.withValues(alpha: 0.7)),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      // Input line: true 2D natural display with cursor & placeholders.
                      Expanded(
                        child: Align(
                          alignment: Alignment.topRight,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.vertical,
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              reverse: true,
                              child: s.doc.isEmpty && s.result != null
                                  ? Text('0', style: TextStyle(fontSize: 22, color: lcdInk))
                                  : MathText(
                                      s.editorLatex,
                                      fallback: s.expression.isEmpty ? '0' : s.expression,
                                      size: 22,
                                      color: lcdInk,
                                    ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (s.error != null)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Text(
                            s.error!,
                            style: TextStyle(
                              color: isDark ? Colors.red.shade300 : Colors.red.shade800,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      else if (s.result != null)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          reverse: true,
                          child: MathText(
                            s.result!.latex,
                            fallback: s.result!.text,
                            size: 27,
                            color: lcdInk,
                          ),
                        )
                      else if (preview != null)
                        Opacity(
                          key: const ValueKey('live_preview'),
                          opacity: 0.65,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            reverse: true,
                            child: MathText(
                              '= ${preview.latex}',
                              fallback: '= ${preview.text}',
                              size: 18,
                              color: lcdInk,
                            ),
                          ),
                        )
                      else
                        const SizedBox(height: 26),
                    ],
                  ),
                ),
              ),
              if (s.stoPending || s.rclPending)
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    children: [
                      for (final v in 'ABCDEFXYM'.split(''))
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ActionChip(
                            key: ValueKey('mem_slot_$v'),
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              '$v=${s.engine.formatCurrent(s.engine.memory[v] ?? 0)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            onPressed: () => s.onMemorySlotTap(v),
                          ),
                        ),
                    ],
                  ),
                ),
              const Expanded(
                flex: 72,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(4, 2, 4, 4),
                  child: Keypad(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LcdBadge extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  const _LcdBadge(this.text, this.bg, this.fg);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
