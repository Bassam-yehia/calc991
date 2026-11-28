import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/ast.dart';
import '../engine/calculator_engine.dart';
import '../engine/complex.dart';
import '../engine/evaluator.dart';
import '../engine/fraction.dart';
import '../engine/math_doc.dart';
import '../engine/parser.dart';
import '../models/history_entry.dart';
import '../models/key_def.dart';

/// UI state for the calculator screen. All math lives in [CalculatorEngine].
class CalculatorState extends ChangeNotifier {
  final CalculatorEngine engine = CalculatorEngine();
  final MathDoc doc = MathDoc();

  String get expression => doc.toEngineString();
  set expression(String value) {
    doc.loadFromExpression(value);
    result = null;
    error = null;
    _previewKey = null;
  }

  String get editorLatex => doc.toLatex(showCursor: result == null && error == null);

  CalcResult? result;
  String? error;
  bool shift = false;
  bool alpha = false;
  bool stoPending = false;
  bool rclPending = false;
  CalcMode mode = CalcMode.comp;
  final List<HistoryEntry> history = [];

  CalcResult? _previewCache;
  String? _previewKey;
  double _evalAns = 0;
  Complex _evalComplexAns = const Complex(0);
  int _engShift = 0;
  bool _dmsActive = false;

  CalcResult? get previewResult {
    if (result != null || error != null) return null;
    final expr = expression;
    if (expr.trim().isEmpty) return null;
    final cacheKey =
        '$expr|${engine.angle.index}|${engine.format.index}|${engine.numberFormatMode.index}|${engine.numberFormatParam}|${engine.complexFormat.index}|${engine.complexMode}|${engine.ans}|${engine.complexAns.re},${engine.complexAns.im}|${engine.memory.values.join(',')}';
    if (_previewKey != cacheKey) {
      _previewKey = cacheKey;
      _previewCache = engine.evaluatePreview(expr);
    }
    return _previewCache;
  }

  AngleMode get angle => engine.angle;
  DisplayFormat get format => engine.format;
  NumberFormatMode get numberFormatMode => engine.numberFormatMode;
  int get numberFormatParam => engine.numberFormatParam;
  ComplexFormat get complexFormat => engine.complexFormat;

  String get formatBadge => switch (engine.numberFormatMode) {
        NumberFormatMode.fix => 'FIX${engine.numberFormatParam}',
        NumberFormatMode.sci => 'SCI${engine.numberFormatParam}',
        NumberFormatMode.norm1 => 'NORM1',
        NumberFormatMode.norm2 => 'NORM2',
      };

  // ---- keypad ----
  void onKey(KeyDef k) {
    switch (k.kind) {
      case KeyKind.shift:
        shift = !shift;
        alpha = false;
      case KeyKind.alpha:
        alpha = !alpha;
        shift = false;
      case KeyKind.input:
        if (alpha && k.alphaInsert != null) {
          _insert(k.alphaInsert!);
        } else if (shift && k.shiftInsert != null) {
          _insert(k.shiftInsert!);
        } else {
          _insert(k.insert);
        }
        shift = false;
        alpha = false;
      case KeyKind.action:
        if (alpha && k.alphaInsert != null) {
          _insert(k.alphaInsert!);
        } else if (shift && k.shiftInsert != null) {
          _insert(k.shiftInsert!);
        } else {
          onAction(k.action!);
        }
        shift = false;
        alpha = false;
    }
    notifyListeners();
  }

  void insertSnippet(String s) {
    _insert(s);
    shift = false;
    alpha = false;
    notifyListeners();
  }

  void insertNumericValue(double value) {
    if (result != null && error == null) {
      doc.clear();
      result = null;
    }
    error = null;
    _engShift = 0;
    _dmsActive = false;
    final raw = value.toString().replaceAll('e', 'E');
    final tokenText = value < 0 ? '($raw)' : raw;
    String latex;
    if (raw.contains('E')) {
      final parts = raw.split('E');
      final exp = int.parse(parts[1]);
      latex = '${parts[0]}\\times 10^{$exp}';
    } else {
      latex = raw;
    }
    if (value < 0) latex = '($latex)';
    doc.insertItem(MathToken(tokenText, latexOverride: latex, atomic: true));
    shift = false;
    alpha = false;
    notifyListeners();
  }

  void clearModifiers() {
    if (!shift && !alpha) return;
    shift = false;
    alpha = false;
    notifyListeners();
  }

  void clearShift() => clearModifiers();

  void dispatchAction(String id) {
    onAction(id);
    shift = false;
    alpha = false;
    notifyListeners();
  }

  void _insert(String s) {
    if (result != null && error == null) {
      // After "=", typing an operator continues from Ans; anything else starts fresh.
      doc.clear();
      if (RegExp(r'^[+\-*/^×÷!%∠]').hasMatch(s)) {
        doc.insertKeypadString('Ans');
      }
      result = null;
    }
    error = null;
    _engShift = 0;
    _dmsActive = false;
    doc.insertKeypadString(s);
  }

  void onAction(String id) {
    switch (id) {
      case 'ac':
        doc.clear();
        result = null;
        error = null;
        stoPending = false;
        rclPending = false;
        _engShift = 0;
        _dmsActive = false;
        _previewKey = null;
      case 'del':
        if (result != null || error != null) {
          result = null;
          error = null;
          _engShift = 0;
          _dmsActive = false;
          doc.moveToEnd();
        } else {
          doc.backspace();
        }
      case 'left':
        if (result != null || error != null) {
          result = null;
          error = null;
          _engShift = 0;
          _dmsActive = false;
          doc.moveToEnd();
        } else {
          doc.moveLeft();
        }
      case 'right':
        if (result != null || error != null) {
          result = null;
          error = null;
          _engShift = 0;
          _dmsActive = false;
          doc.moveToStart();
        } else {
          doc.moveRight();
        }
      case 'up':
        if (result != null || error != null) {
          result = null;
          error = null;
          _engShift = 0;
          _dmsActive = false;
        }
        doc.moveUp();
      case 'down':
        if (result != null || error != null) {
          result = null;
          error = null;
          _engShift = 0;
          _dmsActive = false;
        }
        doc.moveDown();
      case 'eq':
        stoPending = false;
        rclPending = false;
        _evaluate();
      case 'sd':
        toggleFormat();
      case 'dms':
        if (result?.value != null) {
          final v = result!.value!;
          if (_dmsActive) {
            _dmsActive = false;
            _reformatStoredScalar(v);
          } else {
            _dmsActive = true;
            _engShift = 0;
            final d = formatDms(v);
            result = CalcResult(
              d.text,
              d.latex,
              value: v,
              complexValue: result!.complexValue,
            );
          }
        } else {
          _insert('°');
        }
      case 'eng':
        if (result?.value != null) {
          final v = result!.value!;
          final eng = formatEng(v, digits: engine.digits, shift: _engShift);
          _engShift = (_engShift + 1) % 4;
          _dmsActive = false;
          result = CalcResult(
            eng.text,
            eng.latex,
            value: v,
            complexValue: result!.complexValue,
          );
        } else {
          _insert('*10^');
        }
      case 'angle':
        cycleAngle();
      case 'sto':
        stoPending = !stoPending;
        rclPending = false;
      case 'rcl':
        rclPending = !rclPending;
        stoPending = false;
      case 'mplus':
        _adjustM(1);
      case 'mminus':
        _adjustM(-1);
    }
  }

  void _adjustM(double sign) {
    stoPending = false;
    rclPending = false;
    try {
      double val;
      if (result?.value != null) {
        val = result!.value!;
      } else if (expression.trim().isNotEmpty) {
        final r = engine.evaluate(expression);
        if (r.value == null) {
          error = 'Math ERROR';
          return;
        }
        val = r.value!;
      } else {
        val = engine.ans;
      }
      final next = engine.memoryAdd(sign * val);
      result = CalcResult(
        'M=${engine.formatCurrent(next)}',
        'M=${engine.formatCurrentLatex(next)}',
        value: next,
      );
      error = null;
      _save();
    } on CalcError catch (e) {
      error = e.message;
    }
  }

  void onMemorySlotTap(String varName) {
    if (stoPending) {
      stoPending = false;
      try {
        double val;
        if (result?.value != null) {
          val = result!.value!;
        } else if (expression.trim().isNotEmpty) {
          final r = engine.evaluate(expression);
          if (r.value == null) {
            error = 'Math ERROR';
            notifyListeners();
            return;
          }
          val = r.value!;
        } else {
          val = engine.ans;
        }
        engine.storeVar(varName, val);
        result = CalcResult(
          '$varName=${engine.formatCurrent(val)}',
          '$varName=${engine.formatCurrentLatex(val)}',
          value: val,
        );
        error = null;
        _save();
      } on CalcError catch (e) {
        error = e.message;
      }
      notifyListeners();
      return;
    }
    if (rclPending) {
      rclPending = false;
    }
    _insert(varName);
    notifyListeners();
  }

  void _evaluate() {
    if (expression.trim().isEmpty) return;
    _engShift = 0;
    _dmsActive = false;
    _evalAns = engine.ans;
    _evalComplexAns = engine.complexAns;
    try {
      final r = engine.evaluate(expression);
      result = r;
      error = null;
      final exprTex = doc.isEmpty ? expression : doc.toLatex(showCursor: false);
      history.insert(0, HistoryEntry(expression, r.text, r.latex, null, exprTex));
      if (history.length > 200) history.removeLast();
      _save();
    } on CalcError catch (e) {
      error = e.message;
      result = null;
    }
  }

  /// CALC: evaluate current expression with user-supplied variable values.
  void evaluateWithVars(Map<String, double> vars) {
    if (expression.trim().isEmpty) return;
    for (final e in vars.entries) {
      if (engine.memory.containsKey(e.key)) {
        engine.memory[e.key] = e.value;
      }
    }
    _engShift = 0;
    _dmsActive = false;
    _evalAns = engine.ans;
    _evalComplexAns = engine.complexAns;
    try {
      var src = autoCloseParentheses(expression.trim());
      var node = parseExpression(src);
      for (final e in vars.entries) {
        if (!engine.memory.containsKey(e.key)) {
          node = substitute(node, e.key, Num(e.value));
        }
      }
      final finalSrc = toText(node);
      final r = engine.evaluate(finalSrc);
      result = r;
      error = null;
      final exprTex = doc.isEmpty ? expression : doc.toLatex(showCursor: false);
      history.insert(0, HistoryEntry(expression, r.text, r.latex, null, exprTex));
      if (history.length > 200) history.removeLast();
      _save();
    } on ParseException catch (e) {
      error = e.toString();
      result = null;
    } on CalcError catch (e) {
      error = e.message;
      result = null;
    }
    notifyListeners();
  }

  /// SOLVE: solve current expression (or lhs=rhs) for [variable] from optional [guess].
  void solveFor(String variable, {double? guess}) {
    final src = expression.trim();
    if (src.isEmpty) return;
    String body;
    if (src.contains('=')) {
      final parts = src.split('=');
      if (parts.length != 2) {
        error = 'Syntax ERROR';
        result = null;
        notifyListeners();
        return;
      }
      body = '(${parts[0]})-(${parts[1]})';
    } else {
      body = src;
    }
    final solveExpr =
        guess != null ? 'solve($body,$variable,$guess)' : 'solve($body,$variable)';
    _engShift = 0;
    _dmsActive = false;
    _evalAns = engine.ans;
    _evalComplexAns = engine.complexAns;
    try {
      final r = engine.evaluate(solveExpr);
      result = r;
      error = null;
      history.insert(0, HistoryEntry(src, r.text, r.latex));
      if (history.length > 200) history.removeLast();
      _save();
    } on CalcError catch (e) {
      error = e.message;
      result = null;
    }
    notifyListeners();
  }

  void _reformatStoredScalar(double v) {
    if (engine.format == DisplayFormat.exactIfPossible) {
      final ex = exactForm(v);
      if (ex != null) {
        result = CalcResult(
          ex.text,
          ex.latex,
          value: v,
          complexValue: result?.complexValue,
          exact: true,
          alternatives: result?.alternatives ?? const [],
        );
        return;
      }
    }
    result = CalcResult(
      engine.formatCurrent(v),
      engine.formatCurrentLatex(v),
      value: v,
      complexValue: result?.complexValue,
      alternatives: result?.alternatives ?? const [],
    );
  }

  // ---- settings ----
  void toggleFormat() {
    if (result != null) {
      _dmsActive = false;
      _engShift = 0;
      final cv = result!.complexValue;
      if (cv != null && !cv.isReal) {
        engine.complexFormat = engine.complexFormat == ComplexFormat.rect
            ? ComplexFormat.polar
            : ComplexFormat.rect;
        result = engine.formatComplexResult(cv);
        notifyListeners();
        _save();
        return;
      }
      final v = result!.value;
      if (v != null) {
        final forms = <({String text, String latex, bool exact})>[];
        void addForm(String text, String latex, bool exact) {
          if (!forms.any((f) => f.text == text)) {
            forms.add((text: text, latex: latex, exact: exact));
          }
        }

        final ex = exactForm(v);
        if (ex != null) addForm(ex.text, ex.latex, true);
        final frac = toFraction(v);
        if (frac != null && frac.isMixedCandidate) {
          addForm(frac.toMixedString(), frac.toMixedLatex(), true);
        }
        addForm(engine.formatCurrent(v), engine.formatCurrentLatex(v), false);

        if (forms.length > 1) {
          final curIdx = forms.indexWhere((f) => f.text == result!.text);
          final next = forms[(curIdx + 1) % forms.length];
          result = CalcResult(
            next.text,
            next.latex,
            value: v,
            complexValue: result!.complexValue,
            exact: next.exact,
            alternatives: result!.alternatives,
          );
          engine.format = next.exact
              ? DisplayFormat.exactIfPossible
              : DisplayFormat.decimal;
          notifyListeners();
          _save();
          return;
        }
      }
    }
    engine.format = engine.format == DisplayFormat.exactIfPossible
        ? DisplayFormat.decimal
        : DisplayFormat.exactIfPossible;
    if (result?.value != null) {
      _reformatStoredScalar(result!.value!);
    }
    notifyListeners();
    _save();
  }

  void _reevalWithSavedAns() {
    if (expression.trim().isEmpty) return;
    try {
      engine.ans = _evalAns;
      engine.complexAns = _evalComplexAns;
      result = engine.evaluate(expression);
      error = null;
    } on CalcError catch (e) {
      error = e.message;
      result = null;
    }
  }

  void setMode(CalcMode m) {
    mode = m;
    engine.complexMode = m == CalcMode.cmplx;
    notifyListeners();
    _save();
  }

  void setAngle(AngleMode a) {
    engine.angle = a;
    if (result != null && expression.isNotEmpty) _reevalWithSavedAns();
    notifyListeners();
    _save();
  }

  void setNumberFormat(NumberFormatMode m, {int? param}) {
    engine.numberFormatMode = m;
    if (param != null) {
      engine.numberFormatParam = param;
    }
    if (m == NumberFormatMode.fix || m == NumberFormatMode.sci) {
      engine.format = DisplayFormat.decimal;
    }
    _dmsActive = false;
    _engShift = 0;
    if (result?.value != null) {
      _reformatStoredScalar(result!.value!);
    }
    notifyListeners();
    _save();
  }

  void setDisplayFormat(DisplayFormat f) {
    engine.format = f;
    _dmsActive = false;
    _engShift = 0;
    if (result?.value != null) {
      _reformatStoredScalar(result!.value!);
    }
    notifyListeners();
    _save();
  }

  void setComplexFormat(ComplexFormat cf) {
    engine.complexFormat = cf;
    if (result?.complexValue != null) {
      final z = result!.complexValue!;
      if (z.isReal && cf == ComplexFormat.rect) {
        _reformatStoredScalar(z.re);
      } else {
        result = engine.formatComplexResult(z);
      }
    } else if (result?.value != null && cf == ComplexFormat.polar) {
      result = engine.formatComplexResult(Complex(result!.value!));
    }
    notifyListeners();
    _save();
  }

  void cycleAngle() {
    engine.angle = AngleMode.values[(engine.angle.index + 1) % AngleMode.values.length];
    if (result != null && expression.isNotEmpty) _reevalWithSavedAns();
    notifyListeners();
    _save();
  }

  void useHistory(HistoryEntry e) {
    doc.loadFromExpression(e.expression);
    result = null;
    error = null;
    notifyListeners();
  }

  void clearHistory() {
    history.clear();
    _save();
    notifyListeners();
  }

  // ---- persistence ----
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('history');
    if (raw != null) {
      history.addAll((jsonDecode(raw) as List).map((e) => HistoryEntry.fromJson(e)));
    }
    engine.angle = AngleMode.values[p.getInt('angle') ?? 0];
    engine.format = DisplayFormat.values[p.getInt('format') ?? 0];
    engine.numberFormatMode = NumberFormatMode.values[
        (p.getInt('numFormatMode') ?? NumberFormatMode.norm2.index)
            .clamp(0, NumberFormatMode.values.length - 1)];
    engine.numberFormatParam = p.getInt('numFormatParam') ?? 9;
    engine.complexFormat = ComplexFormat.values[
        (p.getInt('complexFormat') ?? 0).clamp(0, ComplexFormat.values.length - 1)];
    mode = CalcMode.values[(p.getInt('calcMode') ?? 0).clamp(0, CalcMode.values.length - 1)];
    engine.complexMode = mode == CalcMode.cmplx;
    engine.ans = p.getDouble('ans') ?? 0;
    final ansRe = p.getDouble('ansRe') ?? engine.ans;
    final ansIm = p.getDouble('ansIm') ?? 0;
    engine.complexAns = Complex(ansRe, ansIm);
    final memRaw = p.getString('memory');
    if (memRaw != null) {
      final decoded = jsonDecode(memRaw) as Map<String, dynamic>;
      for (final e in decoded.entries) {
        if (engine.memory.containsKey(e.key) && e.value is num) {
          engine.memory[e.key] = (e.value as num).toDouble();
        }
      }
    }
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('history', jsonEncode(history.map((e) => e.toJson()).toList()));
    await p.setInt('angle', engine.angle.index);
    await p.setInt('format', engine.format.index);
    await p.setInt('numFormatMode', engine.numberFormatMode.index);
    await p.setInt('numFormatParam', engine.numberFormatParam);
    await p.setInt('complexFormat', engine.complexFormat.index);
    await p.setInt('calcMode', mode.index);
    await p.setDouble('ans', engine.ans);
    await p.setDouble('ansRe', engine.complexAns.re);
    await p.setDouble('ansIm', engine.complexAns.im);
    await p.setString('memory', jsonEncode(engine.memory));
  }
}
