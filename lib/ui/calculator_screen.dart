import 'dart:math' as math;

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
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                    decimal: true,
                  ),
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
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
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
            keyboardType: const TextInputType.numberWithOptions(
              signed: true,
              decimal: true,
            ),
            decoration: const InputDecoration(
              labelText: 'Initial guess (optional)',
              isDense: true,
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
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

  /// Widest the calculator gets. Beyond this the keys would stretch into slabs
  /// on tablets and desktop windows, so the whole body is centred instead.
  static const double maxBodyWidth = 560;
  static const double _horizontalPadding = 10;
  static const double _minDisplayHeight = 118;
  static const double _maxDisplayHeight = 190;
  static const double _variableBarHeight = 42;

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
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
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
    final showVariables = s.stoPending || s.rclPending;
    final variableBar = showVariables ? _variableBarHeight : 0.0;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: theme.colorScheme.surface,
        titleSpacing: 16,
        title: const Text(
          'Calc 991',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Mode',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.grid_view, size: 21),
            onPressed: () => showModeSheet(context),
          ),
          IconButton(
            tooltip: 'Setup',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.tune, size: 21),
            onPressed: () => showSetupSheet(context),
          ),
          IconButton(
            tooltip: 'Graph',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.show_chart, size: 21),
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
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.apps, size: 21),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ToolsScreen()),
            ),
          ),
          IconButton(
            tooltip: 'History',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.history, size: 21),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HistoryScreen()),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Focus(
        autofocus: true,
        onKeyEvent: (_, event) => _handleHardwareKey(s, event),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final bodyWidth = math.min(
                constraints.maxWidth - _horizontalPadding * 2,
                maxBodyWidth,
              );
              final metrics = KeypadMetrics.resolve(
                width: bodyWidth,
                maxHeight:
                    constraints.maxHeight -
                    _minDisplayHeight -
                    variableBar -
                    12,
              );
              final keypadHeight = metrics.totalHeight;
              final displayHeight =
                  (constraints.maxHeight - keypadHeight - variableBar - 10)
                      .clamp(_minDisplayHeight, _maxDisplayHeight);

              return Center(
                child: SizedBox(
                  width: bodyWidth,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        height: displayHeight,
                        child: _DisplayPanel(
                          state: s,
                          isDark: isDark,
                          height: displayHeight,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (showVariables)
                        SizedBox(
                          height: variableBar,
                          child: _VariableBar(state: s),
                        ),
                      SizedBox(
                        height: keypadHeight,
                        child: Keypad(metrics: metrics),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// LCD-style display: indicator strip, the expression being typed, and the
/// result underneath, all anchored to the bottom right the way a calculator
/// display reads.
class _DisplayPanel extends StatelessWidget {
  final CalculatorState state;
  final bool isDark;
  final double height;

  const _DisplayPanel({
    required this.state,
    required this.isDark,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final s = state;
    final lcdTop = isDark ? const Color(0xFF141B18) : const Color(0xFFF6FAF4);
    final lcdBottom = isDark
        ? const Color(0xFF0C110F)
        : const Color(0xFFE3EDE0);
    final lcdBorder = isDark
        ? const Color(0xFF2C3B34)
        : const Color(0xFFB9C7B4);
    final lcdInk = isDark ? const Color(0xFFE9F4EC) : const Color(0xFF142117);
    final errorColor = isDark
        ? const Color(0xFFFFB4AB)
        : const Color(0xFFB3261E);
    final preview = s.previewResult;

    final expressionSize = (height * 0.105).clamp(17.0, 26.0);
    final resultSize = (height * 0.15).clamp(24.0, 40.0);
    final resultLineHeight = (resultSize * 1.9).clamp(40.0, 72.0);

    // Math that is taller than one line (fractions, integrals) is scaled down
    // to sit inside the result line instead of spilling over the panel edge.
    Widget fitRight(Widget child) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: child,
    );

    Widget resultArea() {
      if (s.error != null) {
        return Align(
          alignment: Alignment.centerRight,
          child: fitRight(
            Text(
              s.error!,
              style: TextStyle(
                color: errorColor,
                fontSize: (height * 0.075).clamp(13.0, 17.0),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }
      if (s.result != null) {
        return Align(
          alignment: Alignment.centerRight,
          child: fitRight(
            MathText(
              s.result!.latex,
              fallback: s.result!.text,
              size: resultSize,
              color: lcdInk,
            ),
          ),
        );
      }
      if (preview != null) {
        return Opacity(
          key: const ValueKey('live_preview'),
          opacity: 0.55,
          child: Align(
            alignment: Alignment.centerRight,
            child: fitRight(
              MathText(
                '= ${preview.latex}',
                fallback: '= ${preview.text}',
                size: resultSize * 0.62,
                color: lcdInk,
              ),
            ),
          ),
        );
      }
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [lcdTop, lcdBottom],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: lcdBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(14, 9, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 18,
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        if (s.shift)
                          _LcdBadge('S', const Color(0xFFE0A100), Colors.white),
                        if (s.alpha)
                          _LcdBadge('A', const Color(0xFFC2403C), Colors.white),
                        if (s.stoPending)
                          _LcdBadge(
                            'STO',
                            const Color(0xFF0F766E),
                            Colors.white,
                          ),
                        if (s.rclPending)
                          _LcdBadge(
                            'RCL',
                            const Color(0xFF0F766E),
                            Colors.white,
                          ),
                        if ((s.engine.memory['M'] ?? 0) != 0)
                          _LcdBadge(
                            'M',
                            lcdInk.withValues(alpha: 0.18),
                            lcdInk,
                          ),
                        _LcdBadge(
                          s.mode.name.toUpperCase(),
                          lcdInk.withValues(alpha: 0.10),
                          lcdInk,
                        ),
                        _LcdBadge(
                          s.angle.name.toUpperCase(),
                          lcdInk.withValues(alpha: 0.10),
                          lcdInk,
                        ),
                        _LcdBadge(
                          s.formatBadge,
                          lcdInk.withValues(alpha: 0.10),
                          lcdInk,
                        ),
                        _LcdBadge(
                          s.format == DisplayFormat.exactIfPossible
                              ? 'MATH'
                              : 'DEC',
                          lcdInk.withValues(alpha: 0.10),
                          lcdInk,
                        ),
                        if (s.complexFormat == ComplexFormat.polar)
                          _LcdBadge(
                            'r∠θ',
                            lcdInk.withValues(alpha: 0.10),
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
                    borderRadius: BorderRadius.circular(4),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Icon(
                        Icons.copy,
                        size: 14,
                        color: lcdInk.withValues(alpha: 0.55),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.bottomRight,
              child: SingleChildScrollView(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: s.doc.isEmpty && s.result != null
                      ? Text(
                          '0',
                          style: TextStyle(
                            fontSize: expressionSize,
                            color: lcdInk.withValues(alpha: 0.75),
                          ),
                        )
                      : MathText(
                          s.editorLatex,
                          fallback: s.expression.isEmpty ? '0' : s.expression,
                          size: expressionSize,
                          color: lcdInk.withValues(alpha: 0.78),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(height: resultLineHeight, child: resultArea()),
        ],
      ),
    );
  }
}

class _VariableBar extends StatelessWidget {
  final CalculatorState state;

  const _VariableBar({required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state;
    return ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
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
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 9.5,
          height: 1.1,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
          color: fg,
        ),
      ),
    );
  }
}
