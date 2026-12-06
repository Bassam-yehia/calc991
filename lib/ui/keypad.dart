import 'dart:math' as math;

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
    KeyDef(
      '(-)',
      insert: '-',
      shiftLabel: '∠',
      shiftInsert: '∠',
      alphaLabel: 'A',
      alphaInsert: 'A',
    ),
    KeyDef(
      'hyp',
      action: 'hyp',
      kind: KeyKind.action,
      shiftLabel: 'arg',
      shiftInsert: 'arg(',
      alphaLabel: 'B',
      alphaInsert: 'B',
    ),
    KeyDef(
      'sin',
      insert: 'sin(',
      shiftLabel: 'sin⁻¹',
      shiftInsert: 'asin(',
      alphaLabel: 'C',
      alphaInsert: 'C',
    ),
    KeyDef(
      'cos',
      insert: 'cos(',
      shiftLabel: 'cos⁻¹',
      shiftInsert: 'acos(',
      alphaLabel: 'D',
      alphaInsert: 'D',
    ),
    KeyDef(
      'tan',
      insert: 'tan(',
      shiftLabel: 'tan⁻¹',
      shiftInsert: 'atan(',
      alphaLabel: 'E',
      alphaInsert: 'E',
    ),
    KeyDef(
      'S⇔D',
      action: 'sd',
      kind: KeyKind.action,
      alphaLabel: 'F',
      alphaInsert: 'F',
    ),
  ],
  [
    KeyDef('STO', action: 'sto', kind: KeyKind.action, shiftLabel: 'M+'),
    KeyDef('RCL', action: 'rcl', kind: KeyKind.action, shiftLabel: 'M−'),
    KeyDef('(', shiftLabel: '%', shiftInsert: '%'),
    KeyDef(
      ')',
      shiftLabel: '=',
      shiftInsert: '=',
      alphaLabel: 'X',
      alphaInsert: 'X',
    ),
    KeyDef(
      ',',
      insert: ',',
      shiftLabel: 'x!',
      shiftInsert: '!',
      alphaLabel: 'Y',
      alphaInsert: 'Y',
    ),
    KeyDef(
      'i',
      shiftLabel: 'Pol',
      shiftInsert: 'Pol(',
      alphaLabel: 'M',
      alphaInsert: 'M',
    ),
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
    KeyDef(
      '×10ˣ',
      insert: '*10^',
      dark: false,
      shiftLabel: 'π',
      shiftInsert: 'pi',
      alphaLabel: 'e',
      alphaInsert: 'e',
    ),
    KeyDef('Ans', dark: false, shiftLabel: 'DRG'),
    KeyDef('=', action: 'eq', kind: KeyKind.action),
  ],
];

/// Keypad geometry, worked out from the space the keypad is given so the keys
/// stay close to square instead of stretching into slabs on tall or wide
/// screens.
class KeypadMetrics {
  final double gap;
  final double controlHeight;
  final double sciRowHeight;
  final double numRowHeight;
  final double sciKeyWidth;
  final double numKeyWidth;

  const KeypadMetrics({
    required this.gap,
    required this.controlHeight,
    required this.sciRowHeight,
    required this.numRowHeight,
    required this.sciKeyWidth,
    required this.numKeyWidth,
  });

  static const int rowCount = 9;

  double get totalHeight =>
      controlHeight +
      sciRowHeight * 4 +
      numRowHeight * 4 +
      gap * (rowCount - 1);

  /// [width] is the width the keypad actually gets; [maxHeight] caps the whole
  /// block so the display above it always keeps its room.
  factory KeypadMetrics.resolve({required double width, double? maxHeight}) {
    const gap = 6.0;
    final sciWidth = math.max(1.0, (width - gap * 5) / 6);
    final numWidth = math.max(1.0, (width - gap * 4) / 5);
    var numHeight = (numWidth * 1.02).clamp(46.0, 88.0);
    var sciHeight = (sciWidth * 0.92).clamp(36.0, 66.0);
    var controlHeight = 34.0;

    if (maxHeight != null) {
      final fixed = controlHeight + gap * (rowCount - 1);
      final room = maxHeight - fixed;
      final needed = sciHeight * 4 + numHeight * 4;
      if (room > 0 && needed > room) {
        final scale = room / needed;
        sciHeight = math.max(30.0, sciHeight * scale);
        numHeight = math.max(40.0, numHeight * scale);
      }
    }

    return KeypadMetrics(
      gap: gap,
      controlHeight: controlHeight,
      sciRowHeight: sciHeight,
      numRowHeight: numHeight,
      sciKeyWidth: sciWidth,
      numKeyWidth: numWidth,
    );
  }
}

enum _KeyRole {
  digit,
  operator,
  function,
  control,
  equals,
  del,
  ac,
  shift,
  alpha,
}

class Keypad extends StatelessWidget {
  final KeypadMetrics metrics;

  const Keypad({super.key, required this.metrics});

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
    final palette = _Palette.of(context);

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

    final controlRow = SizedBox(
      height: metrics.controlHeight,
      child: Row(
        spacing: metrics.gap,
        children: [
          for (final k in controlRowKeys)
            Expanded(
              child: _KeyButton(
                key: _keyForControl(k),
                def: k,
                shifted: state.shift,
                alphad: state.alpha,
                label: k.label,
                palette: palette,
                height: metrics.controlHeight,
                fontSize: math.min(11.0, metrics.controlHeight * 0.38),
                radius: 8,
                compact: true,
                onTap: () => handleTap(k),
              ),
            ),
        ],
      ),
    );

    Widget functionRow(List<KeyDef> row) => SizedBox(
      height: metrics.sciRowHeight,
      child: Row(
        spacing: metrics.gap,
        children: [
          for (final k in row)
            Expanded(
              child: _KeyButton(
                key: _keyForSci(k),
                def: k,
                shifted: state.shift,
                alphad: state.alpha,
                label: k.label,
                palette: palette,
                height: metrics.sciRowHeight,
                fontSize: (metrics.sciRowHeight * 0.42).clamp(12.0, 17.0),
                radius: 12,
                compact: true,
                onTap: () => handleTap(k),
              ),
            ),
        ],
      ),
    );

    Widget numberRow(List<KeyDef> row) => SizedBox(
      height: metrics.numRowHeight,
      child: Row(
        spacing: metrics.gap,
        children: [
          for (final k in row)
            Expanded(
              child: _KeyButton(
                def: k,
                shifted: state.shift,
                alphad: state.alpha,
                label: k.label,
                palette: palette,
                height: metrics.numRowHeight,
                fontSize: (metrics.numRowHeight * 0.42).clamp(18.0, 30.0),
                radius: 16,
                compact: false,
                onTap: () => handleTap(k),
              ),
            ),
        ],
      ),
    );

    return Column(
      spacing: metrics.gap,
      children: [
        controlRow,
        for (final row in sciRows) functionRow(row),
        for (final row in numRows) numberRow(row),
      ],
    );
  }
}

class _KeyButton extends StatelessWidget {
  final KeyDef def;
  final bool shifted;
  final bool alphad;
  final String label;
  final _Palette palette;
  final double height;
  final double fontSize;
  final double radius;
  final bool compact;
  final VoidCallback onTap;

  const _KeyButton({
    super.key,
    required this.def,
    required this.shifted,
    required this.alphad,
    required this.label,
    required this.palette,
    required this.height,
    required this.fontSize,
    required this.radius,
    required this.compact,
    required this.onTap,
  });

  _KeyRole get _role {
    if (def.action == 'eq') return _KeyRole.equals;
    if (def.action == 'del') return _KeyRole.del;
    if (def.action == 'ac') return _KeyRole.ac;
    if (def.kind == KeyKind.shift) return _KeyRole.shift;
    if (def.kind == KeyKind.alpha) return _KeyRole.alpha;
    if (const {'×', '÷', '+', '−'}.contains(def.label))
      return _KeyRole.operator;
    if (def.kind == KeyKind.action) return _KeyRole.control;
    if (!def.dark) return _KeyRole.digit;
    return _KeyRole.function;
  }

  @override
  Widget build(BuildContext context) {
    final role = _role;
    final isActiveToggle =
        (role == _KeyRole.shift && shifted) ||
        (role == _KeyRole.alpha && alphad) ||
        ((def.action == 'sto' && context.watch<CalculatorState>().stoPending) ||
            (def.action == 'rcl' &&
                context.watch<CalculatorState>().rclPending));

    final bg = palette.backgroundFor(role, active: isActiveToggle);
    final fg = palette.foregroundFor(role, active: isActiveToggle);
    final hasMicro = def.shiftLabel != null || def.alphaLabel != null;
    final microSize = (height * 0.21).clamp(8.0, 10.0);
    final microInset = hasMicro ? microSize + 4 : 0.0;

    return Material(
      color: bg,
      elevation: role == _KeyRole.digit || role == _KeyRole.operator ? 1.5 : 0,
      shadowColor: Colors.black.withValues(alpha: 0.25),
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        splashColor: fg.withValues(alpha: 0.12),
        onTap: onTap,
        child: Stack(
          children: [
            if (hasMicro)
              Positioned(
                top: 3,
                left: 5,
                right: 5,
                child: Row(
                  mainAxisAlignment:
                      def.shiftLabel != null && def.alphaLabel != null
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
                              fontSize: microSize,
                              height: 1.0,
                              fontWeight: shifted
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: palette.shiftHint(active: shifted),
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
                              fontSize: microSize,
                              height: 1.0,
                              fontWeight: alphad
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: palette.alphaHint(active: alphad),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.only(
                  top: microInset,
                  bottom: hasMicro ? 2 : 0,
                ),
                child: Center(child: _keyContent(fg, microInset)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _keyContent(Color fg, double microInset) {
    if (def.action == 'left' ||
        def.action == 'right' ||
        def.action == 'up' ||
        def.action == 'down') {
      return Icon(
        _arrowIcon,
        size: (height - microInset).clamp(14.0, 22.0),
        color: fg,
      );
    }
    if (def.label == '□/□') {
      return _FractionGlyph(
        color: fg,
        size: (height - microInset).clamp(14.0, 22.0),
      );
    }
    if (def.label == '×10ˣ') {
      // Drawn as a raised "x": the modifier-letter glyph is missing from many
      // fonts and renders as a box.
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '×10',
              style: TextStyle(
                fontSize: fontSize * 0.92,
                height: 1.0,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
            Padding(
              padding: EdgeInsets.only(top: fontSize * 0.06),
              child: Text(
                'x',
                style: TextStyle(
                  fontSize: fontSize * 0.6,
                  height: 1.0,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          fontSize: fontSize,
          height: 1.0,
          fontWeight: _role == _KeyRole.function || _role == _KeyRole.control
              ? FontWeight.w500
              : FontWeight.w700,
          letterSpacing: _role == _KeyRole.function ? 0.1 : 0,
          color: fg,
        ),
      ),
    );
  }

  IconData get _arrowIcon {
    switch (def.action) {
      case 'left':
        return Icons.keyboard_arrow_left_rounded;
      case 'right':
        return Icons.keyboard_arrow_right_rounded;
      case 'up':
        return Icons.keyboard_arrow_up_rounded;
      default:
        return Icons.keyboard_arrow_down_rounded;
    }
  }
}

/// Drawn fraction template: two small boxes above and below a rule. Replaces
/// the "□/□" glyphs, which show up as tofu on fonts without those symbols.
class _FractionGlyph extends StatelessWidget {
  final Color color;
  final double size;

  const _FractionGlyph({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    final box = BoxDecoration(
      border: Border.all(color: color, width: 1.2),
      borderRadius: BorderRadius.circular(1.5),
    );
    final w = size * 0.78;
    final h = size * 0.26;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: w, height: h, decoration: box),
        Container(
          width: w * 1.15,
          height: 1.2,
          margin: const EdgeInsets.symmetric(vertical: 1.6),
          color: color,
        ),
        Container(width: w, height: h, decoration: box),
      ],
    );
  }
}

class _Palette {
  final bool isDark;
  final Color digitBg;
  final Color digitFg;
  final Color operatorBg;
  final Color operatorFg;
  final Color functionBg;
  final Color functionFg;
  final Color controlBg;
  final Color controlFg;
  final Color equalsBg;
  final Color equalsFg;
  final Color delBg;
  final Color delFg;
  final Color acBg;
  final Color acFg;
  final Color shiftBg;
  final Color shiftFg;
  final Color alphaBg;
  final Color alphaFg;
  final Color shiftHintIdle;
  final Color alphaHintIdle;

  const _Palette({
    required this.isDark,
    required this.digitBg,
    required this.digitFg,
    required this.operatorBg,
    required this.operatorFg,
    required this.functionBg,
    required this.functionFg,
    required this.controlBg,
    required this.controlFg,
    required this.equalsBg,
    required this.equalsFg,
    required this.delBg,
    required this.delFg,
    required this.acBg,
    required this.acFg,
    required this.shiftBg,
    required this.shiftFg,
    required this.alphaBg,
    required this.alphaFg,
    required this.shiftHintIdle,
    required this.alphaHintIdle,
  });

  factory _Palette.of(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final scheme = theme.colorScheme;
    if (isDark) {
      return _Palette(
        isDark: true,
        digitBg: const Color(0xFF2C333D),
        digitFg: const Color(0xFFF3F6FA),
        operatorBg: const Color(0xFF35405A),
        operatorFg: const Color(0xFFBBD3FF),
        functionBg: const Color(0xFF20262E),
        functionFg: const Color(0xFFD7DEE8),
        controlBg: const Color(0xFF272E38),
        controlFg: const Color(0xFFCFD8E4),
        equalsBg: scheme.primary,
        equalsFg: scheme.onPrimary,
        delBg: const Color(0xFF8A4B12),
        delFg: const Color(0xFFFFE0BE),
        acBg: const Color(0xFF8C2F2F),
        acFg: const Color(0xFFFFDAD6),
        shiftBg: const Color(0xFF7A5A05),
        shiftFg: const Color(0xFFFFE9A8),
        alphaBg: const Color(0xFF7A2A38),
        alphaFg: const Color(0xFFFFD9DD),
        shiftHintIdle: const Color(0xFFD8B24C),
        alphaHintIdle: const Color(0xFFE79494),
      );
    }
    return _Palette(
      isDark: false,
      digitBg: Colors.white,
      digitFg: const Color(0xFF131A22),
      operatorBg: const Color(0xFFDCE8F8),
      operatorFg: const Color(0xFF12406F),
      functionBg: const Color(0xFFEDF1F6),
      functionFg: const Color(0xFF29323E),
      controlBg: const Color(0xFFE3E9F1),
      controlFg: const Color(0xFF2C3846),
      equalsBg: scheme.primary,
      equalsFg: scheme.onPrimary,
      delBg: const Color(0xFFF6B45E),
      delFg: const Color(0xFF3A2408),
      acBg: const Color(0xFFE8726C),
      acFg: const Color(0xFF3A0B08),
      shiftBg: const Color(0xFFFFD65A),
      shiftFg: const Color(0xFF3A2A00),
      alphaBg: const Color(0xFFF6A9A0),
      alphaFg: const Color(0xFF42100C),
      shiftHintIdle: const Color(0xFF9A6A00),
      alphaHintIdle: const Color(0xFFB33A3A),
    );
  }

  Color backgroundFor(_KeyRole role, {bool active = false}) {
    switch (role) {
      case _KeyRole.digit:
        return digitBg;
      case _KeyRole.operator:
        return operatorBg;
      case _KeyRole.function:
        return functionBg;
      case _KeyRole.control:
        return controlBg;
      case _KeyRole.equals:
        return equalsBg;
      case _KeyRole.del:
        return delBg;
      case _KeyRole.ac:
        return acBg;
      case _KeyRole.shift:
        return active ? const Color(0xFFFFC22E) : shiftBg;
      case _KeyRole.alpha:
        return active ? const Color(0xFFF07C6E) : alphaBg;
    }
  }

  Color foregroundFor(_KeyRole role, {bool active = false}) {
    switch (role) {
      case _KeyRole.digit:
        return digitFg;
      case _KeyRole.operator:
        return operatorFg;
      case _KeyRole.function:
        return functionFg;
      case _KeyRole.control:
        return controlFg;
      case _KeyRole.equals:
        return equalsFg;
      case _KeyRole.del:
        return delFg;
      case _KeyRole.ac:
        return acFg;
      case _KeyRole.shift:
        return active ? const Color(0xFF241A00) : shiftFg;
      case _KeyRole.alpha:
        return active ? const Color(0xFF2A0806) : alphaFg;
    }
  }

  Color shiftHint({bool active = false}) =>
      active ? const Color(0xFFFFC22E) : shiftHintIdle;

  Color alphaHint({bool active = false}) =>
      active ? const Color(0xFFF07C6E) : alphaHintIdle;
}
