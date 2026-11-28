import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/key_def.dart';
import '../state/calculator_state.dart';
import 'calculator_screen.dart';
import 'mode_sheet.dart';
import 'optn_sheet.dart';
import 'setup_sheet.dart';

const List<KeyDef> controlRowKeys = [
  KeyDef('SHIFT', kind: KeyKind.shift),
  KeyDef('ALPHA', kind: KeyKind.alpha),
  KeyDef('◀', action: 'left', kind: KeyKind.action),
  KeyDef('▲', action: 'up', kind: KeyKind.action),
  KeyDef('▼', action: 'down', kind: KeyKind.action),
  KeyDef('▶', action: 'right', kind: KeyKind.action),
  KeyDef('MODE', action: 'mode', kind: KeyKind.action, shiftLabel: 'SETUP'),
  KeyDef('OPTN', action: 'optn', kind: KeyKind.action),
];

const List<List<KeyDef>> sciRows = [
  [
    KeyDef('CALC', action: 'calc', kind: KeyKind.action, shiftLabel: 'SOLVE'),
    KeyDef('□/□', insert: 'frac(', shiftLabel: 'a b/c', shiftInsert: 'mfrac('),
    KeyDef('√', insert: 'sqrt(', shiftLabel: '∛', shiftInsert: 'cbrt('),
    KeyDef('x²', insert: '^2', shiftLabel: 'x³', shiftInsert: '^3'),
    KeyDef('xʸ', insert: '^', shiftLabel: 'ʸ√', shiftInsert: 'root('),
    KeyDef('log', insert: 'log(', shiftLabel: '10ˣ', shiftInsert: '10^'),
  ],
  [
    KeyDef('ln', insert: 'ln(', shiftLabel: 'eˣ', shiftInsert: 'e^'),
    KeyDef('logₐ', insert: 'logbase(', shiftLabel: 'abs', shiftInsert: 'abs('),
    KeyDef('∫', insert: 'int(', shiftLabel: 'Σ', shiftInsert: 'sum('),
    KeyDef('d/dx', insert: 'diff(', shiftLabel: 'lim', shiftInsert: 'lim('),
    KeyDef('x', insert: 'x', shiftLabel: 'Π', shiftInsert: 'prod('),
    KeyDef('°′″', action: 'dms', kind: KeyKind.action, shiftLabel: 'ENG'),
  ],
  [
    KeyDef('(-)', insert: '-', shiftLabel: '∠', shiftInsert: '∠', alphaLabel: 'A', alphaInsert: 'A'),
    KeyDef('hyp', action: 'hyp', kind: KeyKind.action, shiftLabel: 'arg', shiftInsert: 'arg(', alphaLabel: 'B', alphaInsert: 'B'),
    KeyDef('sin', insert: 'sin(', shiftLabel: 'sin⁻¹', shiftInsert: 'asin(', alphaLabel: 'C', alphaInsert: 'C'),
    KeyDef('cos', insert: 'cos(', shiftLabel: 'cos⁻¹', shiftInsert: 'acos(', alphaLabel: 'D', alphaInsert: 'D'),
    KeyDef('tan', insert: 'tan(', shiftLabel: 'tan⁻¹', shiftInsert: 'atan(', alphaLabel: 'E', alphaInsert: 'E'),
    KeyDef('S⇔D', action: 'sd', kind: KeyKind.action, alphaLabel: 'F', alphaInsert: 'F'),
  ],
  [
    KeyDef('STO', action: 'sto', kind: KeyKind.action, shiftLabel: 'M+'),
    KeyDef('RCL', action: 'rcl', kind: KeyKind.action, shiftLabel: 'M−'),
    KeyDef('(', shiftLabel: '%', shiftInsert: '%'),
    KeyDef(')', shiftLabel: '=', shiftInsert: '=', alphaLabel: 'X', alphaInsert: 'X'),
    KeyDef(',', insert: ',', shiftLabel: 'x!', shiftInsert: '!', alphaLabel: 'Y', alphaInsert: 'Y'),
    KeyDef('i', shiftLabel: 'Pol', shiftInsert: 'Pol(', alphaLabel: 'M', alphaInsert: 'M'),
  ],
];

const List<List<KeyDef>> numRows = [
  [
    KeyDef('7', dark: false),
    KeyDef('8', dark: false),
    KeyDef('9', dark: false),
    KeyDef('DEL', action: 'del', kind: KeyKind.action),
    KeyDef('AC', action: 'ac', kind: KeyKind.action),
  ],
  [
    KeyDef('4', dark: false),
    KeyDef('5', dark: false),
    KeyDef('6', dark: false),
    KeyDef('×', insert: '*', shiftLabel: 'nPr', shiftInsert: 'nPr('),
    KeyDef('÷', insert: '/', shiftLabel: 'nCr', shiftInsert: 'nCr('),
  ],
  [
    KeyDef('1', dark: false),
    KeyDef('2', dark: false),
    KeyDef('3', dark: false),
    KeyDef('+', shiftLabel: 'Rec', shiftInsert: 'Rec('),
    KeyDef('−', insert: '-', shiftLabel: 'Mod', shiftInsert: 'mod('),
  ],
  [
    KeyDef('0', dark: false, shiftLabel: 'Ran#', shiftInsert: 'Ran#'),
    KeyDef('.', dark: false, shiftLabel: 'RanInt', shiftInsert: 'randInt('),
    KeyDef('×10ˣ', insert: '*10^', dark: false, shiftLabel: 'π', shiftInsert: 'pi', alphaLabel: 'e', alphaInsert: 'e'),
    KeyDef('Ans', dark: false, shiftLabel: 'DRG'),
    KeyDef('=', action: 'eq', kind: KeyKind.action),
  ],
];

class Keypad extends StatelessWidget {
  const Keypad({super.key});

  Key? _keyForControl(KeyDef k) {
    if (k.action == 'left') return const ValueKey('nav_left');
    if (k.action == 'up') return const ValueKey('nav_up');
    if (k.action == 'down') return const ValueKey('nav_down');
    if (k.action == 'right') return const ValueKey('nav_right');
    if (k.action != null) return ValueKey('ctrl_${k.action}');
    if (k.kind == KeyKind.shift) return const ValueKey('ctrl_shift');
    if (k.kind == KeyKind.alpha) return const ValueKey('ctrl_alpha');
    return null;
  }

  Key? _keyForSci(KeyDef k) {
    if (k.insert == 'frac(') return const ValueKey('nav_frac');
    if (k.action != null) return ValueKey('sci_${k.action}');
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CalculatorState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final scheme = theme.colorScheme;

    // Authentic scientific hardware-inspired key colors
    final shiftColor = isDark ? const Color(0xFF8C6200) : const Color(0xFFFFD54F);
    final shiftFg = isDark ? Colors.white : const Color(0xFF3E2723);
    final alphaColor = isDark ? const Color(0xFF8B2E3C) : const Color(0xFFFFAB91);
    final alphaFg = isDark ? Colors.white : const Color(0xFF4E1118);
    final delColor = isDark ? const Color(0xFFBF5000) : const Color(0xFFFFB74D);
    final acColor = isDark ? const Color(0xFFB71C1C) : const Color(0xFFE57373);
    final delAcFg = isDark ? Colors.white : const Color(0xFF211111);
    final sciBg = isDark ? const Color(0xFF252A34) : const Color(0xFFDFE5EC);
    final sciFg = isDark ? const Color(0xFFE8ECF4) : const Color(0xFF1A2230);
    final ctrlBg = isDark ? const Color(0xFF2F3643) : const Color(0xFFD0D8E4);
    final numBg = isDark ? const Color(0xFF3B4252) : const Color(0xFFFFFFFF);
    final numFg = isDark ? const Color(0xFFF5F7FA) : const Color(0xFF14181F);

    void handleTap(KeyDef k) {
      HapticFeedback.selectionClick();
      if (k.kind == KeyKind.action && !state.alpha) {
        if (k.action == 'mode') {
          if (state.shift) {
            state.clearModifiers();
            showSetupSheet(context);
          } else {
            showModeSheet(context);
          }
          return;
        }
        if (k.action == 'optn') {
          state.clearModifiers();
          showOptnSheet(context);
          return;
        }
        if (k.action == 'hyp' && !state.shift) {
          showOptnSheet(context, initialCategory: 'Hyperbolic');
          return;
        }
        if (k.action == 'calc') {
          if (state.shift) {
            state.clearModifiers();
            showSolveDialog(context);
          } else {
            showCalcDialog(context);
          }
          return;
        }
        if (k.action == 'dms' && state.shift) {
          state.dispatchAction('eng');
          return;
        }
        if (k.action == 'sto' && state.shift) {
          state.dispatchAction('mplus');
          return;
        }
        if (k.action == 'rcl' && state.shift) {
          state.dispatchAction('mminus');
          return;
        }
      }
      if (k.insert == 'Ans' && state.shift) {
        state.dispatchAction('angle');
        return;
      }
      context.read<CalculatorState>().onKey(k);
    }

    Color bgFor(KeyDef k) {
      if (k.action == 'eq') return scheme.primary;
      if (k.action == 'del') return delColor;
      if (k.action == 'ac') return acColor;
      if (k.kind == KeyKind.shift) {
        return state.shift ? Colors.amber.shade600 : shiftColor;
      }
      if (k.kind == KeyKind.alpha) {
        return state.alpha ? Colors.deepOrange.shade500 : alphaColor;
      }
      if ((k.action == 'sto' && state.stoPending) ||
          (k.action == 'rcl' && state.rclPending)) {
        return scheme.primaryContainer;
      }
      return k.dark ? sciBg : numBg;
    }

    Color fgFor(KeyDef k) {
      if (k.action == 'eq') return scheme.onPrimary;
      if (k.action == 'del' || k.action == 'ac') return delAcFg;
      if (k.kind == KeyKind.shift) return state.shift ? Colors.black : shiftFg;
      if (k.kind == KeyKind.alpha) return state.alpha ? Colors.white : alphaFg;
      return k.dark ? sciFg : numFg;
    }

    return Column(
      children: [
        SizedBox(
          height: 30,
          child: Row(
            children: [
              for (final k in controlRowKeys)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 1),
                    child: _KeyButton(
                      key: _keyForControl(k),
                      def: k,
                      shifted: state.shift,
                      alphad: state.alpha,
                      label: k.label,
                      bgColor: k.kind == KeyKind.shift || k.kind == KeyKind.alpha
                          ? bgFor(k)
                          : ctrlBg,
                      fgColor: k.kind == KeyKind.shift || k.kind == KeyKind.alpha
                          ? fgFor(k)
                          : sciFg,
                      compact: true,
                      onTap: () => handleTap(k),
                    ),
                  ),
                ),
            ],
          ),
        ),
        for (final row in sciRows)
          Expanded(
            flex: 9,
            child: Row(
              children: [
                for (final k in row)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(1.5),
                      child: _KeyButton(
                        key: _keyForSci(k),
                        def: k,
                        shifted: state.shift,
                        alphad: state.alpha,
                        label: k.label,
                        bgColor: bgFor(k),
                        fgColor: fgFor(k),
                        compact: true,
                        onTap: () => handleTap(k),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        for (final row in numRows)
          Expanded(
            flex: 12,
            child: Row(
              children: [
                for (final k in row)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: _KeyButton(
                        def: k,
                        shifted: state.shift,
                        alphad: state.alpha,
                        label: k.label,
                        bgColor: bgFor(k),
                        fgColor: fgFor(k),
                        compact: false,
                        onTap: () => handleTap(k),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _KeyButton extends StatelessWidget {
  final KeyDef def;
  final bool shifted;
  final bool alphad;
  final String label;
  final Color bgColor;
  final Color fgColor;
  final bool compact;
  final VoidCallback onTap;

  const _KeyButton({
    super.key,
    required this.def,
    required this.shifted,
    required this.alphad,
    required this.label,
    required this.bgColor,
    required this.fgColor,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasMicro = def.shiftLabel != null || def.alphaLabel != null;
    final shiftColor = shifted
        ? (isDark ? const Color(0xFFFFCA28) : const Color(0xFFE65100))
        : (isDark ? const Color(0xFFE0B44A) : const Color(0xFF9E5A00));
    final alphaColor = alphad
        ? (isDark ? const Color(0xFFFF8A80) : const Color(0xFFC62828))
        : (isDark ? const Color(0xFFEF9A9A) : const Color(0xFFB71C1C));

    return Material(
      color: bgColor,
      elevation: def.dark ? 0.5 : 1.5,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (hasMicro)
              Positioned(
                top: 1.5,
                left: 3,
                right: 3,
                child: Row(
                  mainAxisAlignment: def.shiftLabel != null && def.alphaLabel != null
                      ? MainAxisAlignment.spaceBetween
                      : (def.alphaLabel != null
                          ? MainAxisAlignment.end
                          : MainAxisAlignment.center),
                  children: [
                    if (def.shiftLabel != null)
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            def.shiftLabel!,
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: shifted ? FontWeight.bold : FontWeight.w500,
                              color: shiftColor,
                            ),
                          ),
                        ),
                      ),
                    if (def.alphaLabel != null)
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            def.alphaLabel!,
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: alphad ? FontWeight.bold : FontWeight.w500,
                              color: alphaColor,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            Padding(
              padding: EdgeInsets.only(
                top: hasMicro ? (compact ? 9 : 11) : 0,
                left: 2,
                right: 2,
                bottom: 1,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: compact ? 13 : 17,
                    fontWeight: def.dark ? FontWeight.w500 : FontWeight.w600,
                    color: fgColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
