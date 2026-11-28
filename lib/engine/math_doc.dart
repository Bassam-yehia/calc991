/// Structured 2D natural-display document tree with cursor navigation inside
/// fractions, roots, powers, integrals, derivatives, limits, sums, and logs.
library;

import 'ast.dart';
import 'parser.dart';

class MathSlot {
  final List<MathItem> items;
  final MathTemplate? owner;

  MathSlot({List<MathItem>? items, this.owner}) : items = items ?? [];

  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;
}

sealed class MathItem {
  const MathItem();
  String toEngineString();
  String toLatex(MathSlot? cursorSlot, int cursorIndex, {bool showCursor = true});
  MathItem clone(MathTemplate? parentOwner);
}

class MathToken extends MathItem {
  final String text;
  final String? latexOverride;
  final bool atomic;

  const MathToken(this.text, {this.latexOverride, this.atomic = false});

  @override
  String toEngineString() => text;

  @override
  String toLatex(MathSlot? cursorSlot, int cursorIndex, {bool showCursor = true}) {
    if (latexOverride != null) return latexOverride!;
    return switch (text) {
      '*' => r'\cdot ',
      '/' => r'\div ',
      'pi' => r'\pi ',
      'inf' => r'\infty ',
      '∠' => r'\angle ',
      '°' => r'^\circ ',
      'Ran#' => r'\mathrm{Ran\#}',
      'Ans' => r'\mathrm{Ans}',
      'sqrt(' => r'\sqrt{',
      'cbrt(' => r'\sqrt[3]{',
      'sin(' => r'\sin(',
      'cos(' => r'\cos(',
      'tan(' => r'\tan(',
      'sec(' => r'\sec(',
      'csc(' => r'\csc(',
      'cot(' => r'\cot(',
      'asin(' => r'\sin^{-1}(',
      'acos(' => r'\cos^{-1}(',
      'atan(' => r'\tan^{-1}(',
      'asec(' => r'\sec^{-1}(',
      'acsc(' => r'\csc^{-1}(',
      'acot(' => r'\cot^{-1}(',
      'sinh(' => r'\sinh(',
      'cosh(' => r'\cosh(',
      'tanh(' => r'\tanh(',
      'asinh(' => r'\sinh^{-1}(',
      'acosh(' => r'\cosh^{-1}(',
      'atanh(' => r'\tanh^{-1}(',
      'ln(' => r'\ln(',
      'log(' => r'\log(',
      'abs(' => r'\mathrm{abs}(',
      'nCr(' => r'\mathrm{nCr}(',
      'nPr(' => r'\mathrm{nPr}(',
      'Pol(' => r'\mathrm{Pol}(',
      'Rec(' => r'\mathrm{Rec}(',
      'rand(' => r'\mathrm{rand}(',
      'randInt(' => r'\mathrm{RanInt}(',
      'mod(' => r'\mathrm{mod}(',
      'gcd(' => r'\mathrm{gcd}(',
      'lcm(' => r'\mathrm{lcm}(',
      'floor(' => r'\mathrm{floor}(',
      'ceil(' => r'\mathrm{ceil}(',
      'round(' => r'\mathrm{round}(',
      'Re(' => r'\mathrm{Re}(',
      'Im(' => r'\mathrm{Im}(',
      'conj(' => r'\mathrm{conj}(',
      'simplify(' => r'\mathrm{simplify}(',
      'expand(' => r'\mathrm{expand}(',
      'factor(' => r'\mathrm{factor}(',
      'taylor(' => r'\mathrm{taylor}(',
      'solve(' => r'\mathrm{solve}(',
      _ => text,
    };
  }

  @override
  MathItem clone(MathTemplate? parentOwner) =>
      MathToken(text, latexOverride: latexOverride, atomic: atomic);
}

abstract class MathTemplate extends MathItem {
  MathSlot? parentSlot;

  MathTemplate({this.parentSlot});

  List<MathSlot> get slots;

  /// Initial slot to enter when newly inserted.
  MathSlot get initialSlot => slots.first;

  /// Vertical navigation (dir < 0 = up, dir > 0 = down) inside this template.
  MathSlot? moveVertical(MathSlot current, int dir) => null;

  /// True when all user-editable slots are empty (ignoring default var names).
  bool get isEmptyForDelete => slots.every((s) => s.isEmpty);
}

String _renderSlot(
  MathSlot slot,
  MathSlot? cursorSlot,
  int cursorIndex, {
  bool showCursor = true,
  String emptyPlaceholder = r'\square',
}) {
  final isActive = showCursor && identical(slot, cursorSlot);
  if (slot.items.isEmpty) {
    return isActive ? r'\textcolor{#FF6D00}{\blacksquare}' : emptyPlaceholder;
  }
  final buf = StringBuffer();
  for (var i = 0; i <= slot.items.length; i++) {
    if (isActive && i == cursorIndex) {
      buf.write(r'\textcolor{#FF6D00}{\vert}');
    }
    if (i < slot.items.length) {
      buf.write(slot.items[i].toLatex(cursorSlot, cursorIndex, showCursor: showCursor));
    }
  }
  return buf.toString();
}

String _slotEngine(MathSlot slot) => slot.items.map((e) => e.toEngineString()).join();

class FracTemplate extends MathTemplate {
  late final MathSlot num;
  late final MathSlot den;

  FracTemplate({super.parentSlot, List<MathItem>? numItems, List<MathItem>? denItems}) {
    num = MathSlot(owner: this, items: numItems);
    den = MathSlot(owner: this, items: denItems);
    for (final it in num.items) {
      if (it is MathTemplate) it.parentSlot = num;
    }
    for (final it in den.items) {
      if (it is MathTemplate) it.parentSlot = den;
    }
  }

  @override
  List<MathSlot> get slots => [num, den];

  @override
  MathSlot get initialSlot => num.isEmpty ? num : den;

  @override
  MathSlot? moveVertical(MathSlot current, int dir) {
    if (dir > 0 && identical(current, num)) return den;
    if (dir < 0 && identical(current, den)) return num;
    return null;
  }

  @override
  String toLatex(MathSlot? cursorSlot, int cursorIndex, {bool showCursor = true}) =>
      '\\frac{${_renderSlot(num, cursorSlot, cursorIndex, showCursor: showCursor)}}{${_renderSlot(den, cursorSlot, cursorIndex, showCursor: showCursor)}}';

  @override
  String toEngineString() => '((${_slotEngine(num)})/(${_slotEngine(den)}))';

  @override
  MathItem clone(MathTemplate? parentOwner) => FracTemplate(
        numItems: num.items.map((e) => e.clone(null)).toList(),
        denItems: den.items.map((e) => e.clone(null)).toList(),
      );
}

class MixedFracTemplate extends MathTemplate {
  late final MathSlot whole;
  late final MathSlot num;
  late final MathSlot den;

  MixedFracTemplate({
    super.parentSlot,
    List<MathItem>? wholeItems,
    List<MathItem>? numItems,
    List<MathItem>? denItems,
  }) {
    whole = MathSlot(owner: this, items: wholeItems);
    num = MathSlot(owner: this, items: numItems);
    den = MathSlot(owner: this, items: denItems);
    for (final s in slots) {
      for (final it in s.items) {
        if (it is MathTemplate) it.parentSlot = s;
      }
    }
  }

  @override
  List<MathSlot> get slots => [whole, num, den];

  @override
  MathSlot get initialSlot => whole.isEmpty ? whole : num;

  @override
  MathSlot? moveVertical(MathSlot current, int dir) {
    if (dir > 0 && identical(current, num)) return den;
    if (dir < 0 && identical(current, den)) return num;
    if (identical(current, whole)) return dir < 0 ? num : den;
    return null;
  }

  @override
  String toLatex(MathSlot? cursorSlot, int cursorIndex, {bool showCursor = true}) =>
      '${_renderSlot(whole, cursorSlot, cursorIndex, showCursor: showCursor)}\\frac{${_renderSlot(num, cursorSlot, cursorIndex, showCursor: showCursor)}}{${_renderSlot(den, cursorSlot, cursorIndex, showCursor: showCursor)}}';

  @override
  String toEngineString() =>
      '((${_slotEngine(whole)})+((${_slotEngine(num)})/(${_slotEngine(den)})))';

  @override
  MathItem clone(MathTemplate? parentOwner) => MixedFracTemplate(
        wholeItems: whole.items.map((e) => e.clone(null)).toList(),
        numItems: num.items.map((e) => e.clone(null)).toList(),
        denItems: den.items.map((e) => e.clone(null)).toList(),
      );
}

class SqrtTemplate extends MathTemplate {
  late final MathSlot radicand;

  SqrtTemplate({super.parentSlot, List<MathItem>? items}) {
    radicand = MathSlot(owner: this, items: items);
    for (final it in radicand.items) {
      if (it is MathTemplate) it.parentSlot = radicand;
    }
  }

  @override
  List<MathSlot> get slots => [radicand];

  @override
  String toLatex(MathSlot? cursorSlot, int cursorIndex, {bool showCursor = true}) =>
      '\\sqrt{${_renderSlot(radicand, cursorSlot, cursorIndex, showCursor: showCursor)}}';

  @override
  String toEngineString() => 'sqrt(${_slotEngine(radicand)})';

  @override
  MathItem clone(MathTemplate? parentOwner) =>
      SqrtTemplate(items: radicand.items.map((e) => e.clone(null)).toList());
}

class NthRootTemplate extends MathTemplate {
  late final MathSlot index;
  late final MathSlot radicand;

  NthRootTemplate({super.parentSlot, List<MathItem>? indexItems, List<MathItem>? radicandItems}) {
    index = MathSlot(owner: this, items: indexItems);
    radicand = MathSlot(owner: this, items: radicandItems);
    for (final it in index.items) {
      if (it is MathTemplate) it.parentSlot = index;
    }
    for (final it in radicand.items) {
      if (it is MathTemplate) it.parentSlot = radicand;
    }
  }

  @override
  List<MathSlot> get slots => [index, radicand];

  @override
  MathSlot get initialSlot => index.isEmpty ? index : radicand;

  @override
  MathSlot? moveVertical(MathSlot current, int dir) {
    if (dir > 0 && identical(current, index)) return radicand;
    if (dir < 0 && identical(current, radicand)) return index;
    return null;
  }

  @override
  String toLatex(MathSlot? cursorSlot, int cursorIndex, {bool showCursor = true}) =>
      '\\sqrt[${_renderSlot(index, cursorSlot, cursorIndex, showCursor: showCursor)}]{${_renderSlot(radicand, cursorSlot, cursorIndex, showCursor: showCursor)}}';

  @override
  String toEngineString() => 'root(${_slotEngine(index)},${_slotEngine(radicand)})';

  @override
  MathItem clone(MathTemplate? parentOwner) => NthRootTemplate(
        indexItems: index.items.map((e) => e.clone(null)).toList(),
        radicandItems: radicand.items.map((e) => e.clone(null)).toList(),
      );
}

class PowTemplate extends MathTemplate {
  late final MathSlot base;
  late final MathSlot exp;

  PowTemplate({super.parentSlot, List<MathItem>? baseItems, List<MathItem>? expItems}) {
    base = MathSlot(owner: this, items: baseItems);
    exp = MathSlot(owner: this, items: expItems);
    for (final it in base.items) {
      if (it is MathTemplate) it.parentSlot = base;
    }
    for (final it in exp.items) {
      if (it is MathTemplate) it.parentSlot = exp;
    }
  }

  @override
  List<MathSlot> get slots => [base, exp];

  @override
  MathSlot get initialSlot => base.isEmpty ? base : exp;

  @override
  MathSlot? moveVertical(MathSlot current, int dir) {
    if (dir < 0 && identical(current, base)) return exp;
    if (dir > 0 && identical(current, exp)) return base;
    return null;
  }

  @override
  String toLatex(MathSlot? cursorSlot, int cursorIndex, {bool showCursor = true}) =>
      '{${_renderSlot(base, cursorSlot, cursorIndex, showCursor: showCursor)}}^{${_renderSlot(exp, cursorSlot, cursorIndex, showCursor: showCursor)}}';

  @override
  String toEngineString() => '((${_slotEngine(base)})^(${_slotEngine(exp)}))';

  @override
  MathItem clone(MathTemplate? parentOwner) => PowTemplate(
        baseItems: base.items.map((e) => e.clone(null)).toList(),
        expItems: exp.items.map((e) => e.clone(null)).toList(),
      );
}

class LogBaseTemplate extends MathTemplate {
  late final MathSlot base;
  late final MathSlot arg;

  LogBaseTemplate({super.parentSlot, List<MathItem>? baseItems, List<MathItem>? argItems}) {
    base = MathSlot(owner: this, items: baseItems);
    arg = MathSlot(owner: this, items: argItems);
    for (final it in base.items) {
      if (it is MathTemplate) it.parentSlot = base;
    }
    for (final it in arg.items) {
      if (it is MathTemplate) it.parentSlot = arg;
    }
  }

  @override
  List<MathSlot> get slots => [base, arg];

  @override
  MathSlot get initialSlot => base.isEmpty ? base : arg;

  @override
  MathSlot? moveVertical(MathSlot current, int dir) {
    if (dir < 0 && identical(current, base)) return arg;
    if (dir > 0 && identical(current, arg)) return base;
    return null;
  }

  @override
  String toLatex(MathSlot? cursorSlot, int cursorIndex, {bool showCursor = true}) =>
      '\\log_{${_renderSlot(base, cursorSlot, cursorIndex, showCursor: showCursor)}}\\left(${_renderSlot(arg, cursorSlot, cursorIndex, showCursor: showCursor)}\\right)';

  @override
  String toEngineString() => 'log(${_slotEngine(arg)},${_slotEngine(base)})';

  @override
  MathItem clone(MathTemplate? parentOwner) => LogBaseTemplate(
        baseItems: base.items.map((e) => e.clone(null)).toList(),
        argItems: arg.items.map((e) => e.clone(null)).toList(),
      );
}

class AbsTemplate extends MathTemplate {
  late final MathSlot arg;

  AbsTemplate({super.parentSlot, List<MathItem>? items}) {
    arg = MathSlot(owner: this, items: items);
    for (final it in arg.items) {
      if (it is MathTemplate) it.parentSlot = arg;
    }
  }

  @override
  List<MathSlot> get slots => [arg];

  @override
  String toLatex(MathSlot? cursorSlot, int cursorIndex, {bool showCursor = true}) =>
      '\\left|${_renderSlot(arg, cursorSlot, cursorIndex, showCursor: showCursor)}\\right|';

  @override
  String toEngineString() => 'abs(${_slotEngine(arg)})';

  @override
  MathItem clone(MathTemplate? parentOwner) =>
      AbsTemplate(items: arg.items.map((e) => e.clone(null)).toList());
}

class IntegralTemplate extends MathTemplate {
  late final MathSlot lo;
  late final MathSlot hi;
  late final MathSlot body;
  late final MathSlot variable;

  IntegralTemplate({
    super.parentSlot,
    List<MathItem>? loItems,
    List<MathItem>? hiItems,
    List<MathItem>? bodyItems,
    List<MathItem>? varItems,
  }) {
    lo = MathSlot(owner: this, items: loItems);
    hi = MathSlot(owner: this, items: hiItems);
    body = MathSlot(owner: this, items: bodyItems);
    variable = MathSlot(owner: this, items: varItems ?? [const MathToken('x')]);
    for (final s in slots) {
      for (final it in s.items) {
        if (it is MathTemplate) it.parentSlot = s;
      }
    }
  }

  @override
  List<MathSlot> get slots => [lo, hi, body, variable];

  @override
  MathSlot get initialSlot => body;

  @override
  bool get isEmptyForDelete => lo.isEmpty && hi.isEmpty && body.isEmpty;

  @override
  MathSlot? moveVertical(MathSlot current, int dir) {
    if (identical(current, body)) return dir < 0 ? hi : lo;
    if (identical(current, lo)) return dir < 0 ? hi : null;
    if (identical(current, hi)) return dir > 0 ? lo : null;
    return null;
  }

  @override
  String toLatex(MathSlot? cursorSlot, int cursorIndex, {bool showCursor = true}) {
    final showBounds = lo.isNotEmpty ||
        hi.isNotEmpty ||
        (showCursor && (identical(cursorSlot, lo) || identical(cursorSlot, hi)));
    final b = _renderSlot(body, cursorSlot, cursorIndex, showCursor: showCursor);
    final v = _renderSlot(variable, cursorSlot, cursorIndex, showCursor: showCursor);
    if (!showBounds) {
      return '\\int $b\\,d$v';
    }
    final l = _renderSlot(lo, cursorSlot, cursorIndex, showCursor: showCursor);
    final h = _renderSlot(hi, cursorSlot, cursorIndex, showCursor: showCursor);
    return '\\int_{$l}^{$h} $b\\,d$v';
  }

  @override
  String toEngineString() {
    final b = _slotEngine(body);
    final v = _slotEngine(variable).isEmpty ? 'x' : _slotEngine(variable);
    final l = _slotEngine(lo);
    final h = _slotEngine(hi);
    if (l.isEmpty && h.isEmpty) {
      return 'int($b,$v)';
    }
    return 'int($b,$v,$l,$h)';
  }

  @override
  MathItem clone(MathTemplate? parentOwner) => IntegralTemplate(
        loItems: lo.items.map((e) => e.clone(null)).toList(),
        hiItems: hi.items.map((e) => e.clone(null)).toList(),
        bodyItems: body.items.map((e) => e.clone(null)).toList(),
        varItems: variable.items.map((e) => e.clone(null)).toList(),
      );
}

class DerivativeTemplate extends MathTemplate {
  late final MathSlot variable;
  late final MathSlot body;
  late final MathSlot at;

  DerivativeTemplate({
    super.parentSlot,
    List<MathItem>? varItems,
    List<MathItem>? bodyItems,
    List<MathItem>? atItems,
  }) {
    variable = MathSlot(owner: this, items: varItems ?? [const MathToken('x')]);
    body = MathSlot(owner: this, items: bodyItems);
    at = MathSlot(owner: this, items: atItems);
    for (final s in slots) {
      for (final it in s.items) {
        if (it is MathTemplate) it.parentSlot = s;
      }
    }
  }

  @override
  List<MathSlot> get slots => [variable, body, at];

  @override
  MathSlot get initialSlot => body;

  @override
  bool get isEmptyForDelete => body.isEmpty && at.isEmpty;

  @override
  MathSlot? moveVertical(MathSlot current, int dir) {
    if (identical(current, variable) && dir < 0) return body;
    if (identical(current, body) && dir > 0) return at;
    if (identical(current, at) && dir < 0) return body;
    return null;
  }

  @override
  String toLatex(MathSlot? cursorSlot, int cursorIndex, {bool showCursor = true}) {
    final v = _renderSlot(variable, cursorSlot, cursorIndex, showCursor: showCursor);
    final b = _renderSlot(body, cursorSlot, cursorIndex, showCursor: showCursor);
    final showAt = at.isNotEmpty || (showCursor && identical(cursorSlot, at));
    if (!showAt) {
      return '\\frac{d}{d$v}\\left($b\\right)';
    }
    final a = _renderSlot(at, cursorSlot, cursorIndex, showCursor: showCursor);
    return '\\left.\\frac{d}{d$v}\\left($b\\right)\\right|_{$v=$a}';
  }

  @override
  String toEngineString() {
    final b = _slotEngine(body);
    final v = _slotEngine(variable).isEmpty ? 'x' : _slotEngine(variable);
    final a = _slotEngine(at);
    return a.isEmpty ? 'diff($b,$v)' : 'diff($b,$v,$a)';
  }

  @override
  MathItem clone(MathTemplate? parentOwner) => DerivativeTemplate(
        varItems: variable.items.map((e) => e.clone(null)).toList(),
        bodyItems: body.items.map((e) => e.clone(null)).toList(),
        atItems: at.items.map((e) => e.clone(null)).toList(),
      );
}

class LimitTemplate extends MathTemplate {
  late final MathSlot variable;
  late final MathSlot target;
  late final MathSlot body;

  LimitTemplate({
    super.parentSlot,
    List<MathItem>? varItems,
    List<MathItem>? targetItems,
    List<MathItem>? bodyItems,
  }) {
    variable = MathSlot(owner: this, items: varItems ?? [const MathToken('x')]);
    target = MathSlot(owner: this, items: targetItems);
    body = MathSlot(owner: this, items: bodyItems);
    for (final s in slots) {
      for (final it in s.items) {
        if (it is MathTemplate) it.parentSlot = s;
      }
    }
  }

  @override
  List<MathSlot> get slots => [variable, target, body];

  @override
  MathSlot get initialSlot => target.isEmpty ? target : body;

  @override
  bool get isEmptyForDelete => target.isEmpty && body.isEmpty;

  @override
  MathSlot? moveVertical(MathSlot current, int dir) {
    if ((identical(current, variable) || identical(current, target)) && dir < 0) {
      return body;
    }
    if (identical(current, body) && dir > 0) return target;
    return null;
  }

  @override
  String toLatex(MathSlot? cursorSlot, int cursorIndex, {bool showCursor = true}) {
    final v = _renderSlot(variable, cursorSlot, cursorIndex, showCursor: showCursor);
    final t = _renderSlot(target, cursorSlot, cursorIndex, showCursor: showCursor);
    final b = _renderSlot(body, cursorSlot, cursorIndex, showCursor: showCursor);
    return '\\lim_{$v\\to $t}\\left($b\\right)';
  }

  @override
  String toEngineString() {
    final v = _slotEngine(variable).isEmpty ? 'x' : _slotEngine(variable);
    return 'lim(${_slotEngine(body)},$v,${_slotEngine(target)})';
  }

  @override
  MathItem clone(MathTemplate? parentOwner) => LimitTemplate(
        varItems: variable.items.map((e) => e.clone(null)).toList(),
        targetItems: target.items.map((e) => e.clone(null)).toList(),
        bodyItems: body.items.map((e) => e.clone(null)).toList(),
      );
}

class SeriesTemplate extends MathTemplate {
  final bool isProd;
  late final MathSlot variable;
  late final MathSlot lo;
  late final MathSlot hi;
  late final MathSlot body;

  SeriesTemplate({
    required this.isProd,
    super.parentSlot,
    List<MathItem>? varItems,
    List<MathItem>? loItems,
    List<MathItem>? hiItems,
    List<MathItem>? bodyItems,
  }) {
    variable = MathSlot(owner: this, items: varItems ?? [const MathToken('k')]);
    lo = MathSlot(owner: this, items: loItems);
    hi = MathSlot(owner: this, items: hiItems);
    body = MathSlot(owner: this, items: bodyItems);
    for (final s in slots) {
      for (final it in s.items) {
        if (it is MathTemplate) it.parentSlot = s;
      }
    }
  }

  @override
  List<MathSlot> get slots => [variable, lo, hi, body];

  @override
  MathSlot get initialSlot => body;

  @override
  bool get isEmptyForDelete => lo.isEmpty && hi.isEmpty && body.isEmpty;

  @override
  MathSlot? moveVertical(MathSlot current, int dir) {
    if (identical(current, body)) return dir < 0 ? hi : lo;
    if ((identical(current, lo) || identical(current, variable)) && dir < 0) return hi;
    if (identical(current, hi) && dir > 0) return lo;
    return null;
  }

  @override
  String toLatex(MathSlot? cursorSlot, int cursorIndex, {bool showCursor = true}) {
    final op = isProd ? r'\prod' : r'\sum';
    final v = _renderSlot(variable, cursorSlot, cursorIndex, showCursor: showCursor);
    final l = _renderSlot(lo, cursorSlot, cursorIndex, showCursor: showCursor);
    final h = _renderSlot(hi, cursorSlot, cursorIndex, showCursor: showCursor);
    final b = _renderSlot(body, cursorSlot, cursorIndex, showCursor: showCursor);
    return '${op}_{$v=$l}^{$h}\\left($b\\right)';
  }

  @override
  String toEngineString() {
    final fn = isProd ? 'prod' : 'sum';
    final v = _slotEngine(variable).isEmpty ? 'k' : _slotEngine(variable);
    return '$fn(${_slotEngine(body)},$v,${_slotEngine(lo)},${_slotEngine(hi)})';
  }

  @override
  MathItem clone(MathTemplate? parentOwner) => SeriesTemplate(
        isProd: isProd,
        varItems: variable.items.map((e) => e.clone(null)).toList(),
        loItems: lo.items.map((e) => e.clone(null)).toList(),
        hiItems: hi.items.map((e) => e.clone(null)).toList(),
        bodyItems: body.items.map((e) => e.clone(null)).toList(),
      );
}

/// Editable 2D math document with active cursor `(slot, index)`.
class MathDoc {
  MathSlot root = MathSlot();
  late MathSlot cursorSlot = root;
  int cursorIndex = 0;

  bool get isEmpty => root.isEmpty;

  void clear() {
    root = MathSlot();
    cursorSlot = root;
    cursorIndex = 0;
  }

  String toEngineString() => _slotEngine(root);

  String toLatex({bool showCursor = true}) {
    if (root.isEmpty) {
      return showCursor ? r'\textcolor{#FF6D00}{\blacksquare}' : '0';
    }
    return _renderSlot(root, cursorSlot, cursorIndex, showCursor: showCursor);
  }

  void moveToStart() {
    cursorSlot = root;
    cursorIndex = 0;
  }

  void moveToEnd() {
    cursorSlot = root;
    cursorIndex = root.items.length;
  }

  bool moveLeft() {
    if (cursorIndex > 0) {
      final prev = cursorSlot.items[cursorIndex - 1];
      if (prev is MathTemplate) {
        final lastSlot = prev.slots.last;
        cursorSlot = lastSlot;
        cursorIndex = lastSlot.items.length;
        return true;
      }
      cursorIndex--;
      return true;
    }
    // At index 0 of a template slot -> previous slot in owner, or exit before owner.
    final owner = cursorSlot.owner;
    if (owner == null) return false;
    final idxInOwner = owner.slots.indexOf(cursorSlot);
    if (idxInOwner > 0) {
      final prevSlot = owner.slots[idxInOwner - 1];
      cursorSlot = prevSlot;
      cursorIndex = prevSlot.items.length;
      return true;
    }
    final parent = owner.parentSlot;
    if (parent == null) return false;
    cursorSlot = parent;
    cursorIndex = parent.items.indexOf(owner);
    return true;
  }

  bool moveRight() {
    if (cursorIndex < cursorSlot.items.length) {
      final next = cursorSlot.items[cursorIndex];
      if (next is MathTemplate) {
        final firstSlot = next.slots.first;
        cursorSlot = firstSlot;
        cursorIndex = 0;
        return true;
      }
      cursorIndex++;
      return true;
    }
    final owner = cursorSlot.owner;
    if (owner == null) return false;
    final idxInOwner = owner.slots.indexOf(cursorSlot);
    if (idxInOwner >= 0 && idxInOwner + 1 < owner.slots.length) {
      final nextSlot = owner.slots[idxInOwner + 1];
      cursorSlot = nextSlot;
      cursorIndex = 0;
      return true;
    }
    final parent = owner.parentSlot;
    if (parent == null) return false;
    cursorSlot = parent;
    cursorIndex = parent.items.indexOf(owner) + 1;
    return true;
  }

  bool moveUp() => _moveVertical(-1);
  bool moveDown() => _moveVertical(1);

  bool _moveVertical(int dir) {
    var slot = cursorSlot;
    while (slot.owner != null) {
      final target = slot.owner!.moveVertical(slot, dir);
      if (target != null) {
        cursorSlot = target;
        cursorIndex = target.items.length;
        return true;
      }
      final parent = slot.owner!.parentSlot;
      if (parent == null) break;
      slot = parent;
    }
    return false;
  }

  void insertItem(MathItem item) {
    if (item is MathTemplate) {
      item.parentSlot = cursorSlot;
      cursorSlot.items.insert(cursorIndex, item);
      cursorSlot = item.initialSlot;
      cursorIndex = cursorSlot.items.length;
    } else {
      cursorSlot.items.insert(cursorIndex, item);
      cursorIndex++;
    }
  }

  /// Wrap preceding contiguous factor (e.g. `12`, `x`, `(a+b)`, or a template)
  /// into a fraction numerator and place cursor in denominator.
  void insertFraction() {
    final numItems = _takePrecedingFactor();
    final frac = FracTemplate(parentSlot: cursorSlot, numItems: numItems);
    cursorSlot.items.insert(cursorIndex, frac);
    cursorSlot = frac.initialSlot;
    cursorIndex = 0;
  }

  /// Insert a mixed fraction template wrapping any preceding factor as whole part.
  void insertMixedFraction() {
    final wholeItems = _takePrecedingFactor();
    final mf = MixedFracTemplate(parentSlot: cursorSlot, wholeItems: wholeItems);
    cursorSlot.items.insert(cursorIndex, mf);
    cursorSlot = mf.initialSlot;
    cursorIndex = 0;
  }

  /// Insert a power template wrapping the preceding factor (or empty base).
  void insertPower({List<MathItem>? fixedExp, List<MathItem>? fixedBase}) {
    final baseItems = fixedBase ?? _takePrecedingFactor();
    final pow = PowTemplate(
      parentSlot: cursorSlot,
      baseItems: baseItems,
      expItems: fixedExp,
    );
    cursorSlot.items.insert(cursorIndex, pow);
    if (fixedExp != null) {
      cursorIndex++;
    } else if (baseItems.isEmpty) {
      cursorSlot = pow.base;
      cursorIndex = 0;
    } else {
      cursorSlot = pow.exp;
      cursorIndex = 0;
    }
  }

  /// Insert a keypad token/template string smartly.
  void insertKeypadString(String s) {
    switch (s) {
      case 'frac(':
        insertFraction();
      case 'mfrac(':
        insertMixedFraction();
      case 'sqrt(':
        insertItem(SqrtTemplate());
      case 'root(':
        insertItem(NthRootTemplate());
      case 'abs(':
        insertItem(AbsTemplate());
      case 'int(':
        insertItem(IntegralTemplate());
      case 'diff(':
        insertItem(DerivativeTemplate());
      case 'lim(':
        insertItem(LimitTemplate());
      case 'sum(':
        insertItem(SeriesTemplate(isProd: false));
      case 'prod(':
        insertItem(SeriesTemplate(isProd: true));
      case 'logbase(':
        insertItem(LogBaseTemplate());
      case '^':
        insertPower();
      case '^2':
        insertPower(fixedExp: [const MathToken('2')]);
      case '^3':
        insertPower(fixedExp: [const MathToken('3')]);
      case 'e^':
        insertPower(fixedBase: [const MathToken('e')]);
      case '10^':
        insertPower(fixedBase: [const MathToken('1'), const MathToken('0')]);
      case '*10^':
        insertItem(const MathToken('*', latexOverride: r'\times '));
        insertPower(fixedBase: [const MathToken('1'), const MathToken('0')]);
      case 'pi' || 'inf' || 'Ans' || '∠' || '°' || 'Ran#':
        insertItem(MathToken(s, atomic: true));
      default:
        if (s.endsWith('(') && s.length > 1) {
          insertItem(MathToken(s, atomic: true));
        } else if (s.length == 1) {
          insertItem(MathToken(s));
        } else {
          for (var i = 0; i < s.length; i++) {
            insertItem(MathToken(s[i]));
          }
        }
    }
  }

  List<MathItem> _takePrecedingFactor() {
    if (cursorIndex == 0) return [];
    final prev = cursorSlot.items[cursorIndex - 1];
    if (prev is MathTemplate) {
      cursorSlot.items.removeAt(cursorIndex - 1);
      cursorIndex--;
      return [prev];
    }
    if (prev is MathToken && prev.text == ')') {
      var depth = 0;
      var start = cursorIndex - 1;
      while (start >= 0) {
        final it = cursorSlot.items[start];
        if (it is MathToken) {
          if (it.text == ')') depth++;
          if (it.text == '(' || it.text.endsWith('(')) {
            depth--;
            if (depth == 0) break;
          }
        }
        start--;
      }
      if (start >= 0) {
        final taken = cursorSlot.items.sublist(start, cursorIndex);
        cursorSlot.items.removeRange(start, cursorIndex);
        cursorIndex = start;
        return taken;
      }
    }
    // Collect contiguous digits/decimal or a single identifier/atomic token.
    bool isNumChar(MathItem it) =>
        it is MathToken && !it.atomic && RegExp(r'^[0-9.]$').hasMatch(it.text);
    if (isNumChar(prev)) {
      var start = cursorIndex - 1;
      while (start > 0 && isNumChar(cursorSlot.items[start - 1])) {
        start--;
      }
      final taken = cursorSlot.items.sublist(start, cursorIndex);
      cursorSlot.items.removeRange(start, cursorIndex);
      cursorIndex = start;
      return taken;
    }
    if (prev is MathToken &&
        (prev.atomic && !'+-*/^,°'.contains(prev.text) ||
            RegExp(r'^[A-Za-z]$').hasMatch(prev.text))) {
      cursorSlot.items.removeAt(cursorIndex - 1);
      cursorIndex--;
      return [prev];
    }
    return [];
  }

  void backspace() {
    if (cursorIndex > 0) {
      final prev = cursorSlot.items[cursorIndex - 1];
      if (prev is MathTemplate) {
        if (prev.isEmptyForDelete) {
          cursorSlot.items.removeAt(cursorIndex - 1);
          cursorIndex--;
        } else {
          // Step inside the template's last slot rather than deleting it whole.
          cursorSlot = prev.slots.last;
          cursorIndex = cursorSlot.items.length;
        }
      } else {
        cursorSlot.items.removeAt(cursorIndex - 1);
        cursorIndex--;
      }
      return;
    }
    // At index 0 of a template slot
    final owner = cursorSlot.owner;
    if (owner == null) return;
    final parent = owner.parentSlot;
    if (parent == null) return;
    if (owner.isEmptyForDelete) {
      final ownerIdx = parent.items.indexOf(owner);
      parent.items.removeAt(ownerIdx);
      cursorSlot = parent;
      cursorIndex = ownerIdx;
    } else {
      moveLeft();
    }
  }

  /// Populate this document from a plain expression string (e.g. from history).
  void loadFromExpression(String src) {
    clear();
    final trimmed = src.trim();
    if (trimmed.isEmpty) return;
    try {
      final node = parseExpression(trimmed);
      _appendAst(node, root);
      moveToEnd();
      return;
    } catch (_) {
      for (var i = 0; i < trimmed.length; i++) {
        insertItem(MathToken(trimmed[i]));
      }
    }
  }

  void _appendAst(Node n, MathSlot target, [int parentPrec = 0]) {
    void emit(MathItem it) {
      if (it is MathTemplate) it.parentSlot = target;
      target.items.add(it);
    }

    void emitParens(void Function(MathSlot inner) build) {
      emit(const MathToken('('));
      build(target);
      emit(const MathToken(')'));
    }

    switch (n) {
      case Num(value: final v):
        final s = (v == v.roundToDouble() && v.abs() < 1e15)
            ? v.toInt().toString()
            : v.toString();
        for (var i = 0; i < s.length; i++) {
          emit(MathToken(s[i]));
        }
      case Const(name: final c):
        emit(MathToken(c, atomic: true));
      case Var(name: final x):
        emit(MathToken(x));
      case Neg(arg: final a):
        if (parentPrec > 2) {
          emitParens((s) {
            s.items.add(const MathToken('-'));
            _appendAst(a, s, 4);
          });
        } else {
          emit(const MathToken('-'));
          _appendAst(a, target, 4);
        }
      case Fact(arg: final a):
        _appendAst(a, target, 6);
        emit(const MathToken('!'));
      case Call(name: final f, args: final a):
        switch (f) {
          case 'sqrt' when a.length == 1:
            final t = SqrtTemplate();
            _appendAst(a[0], t.radicand);
            emit(t);
          case 'root' when a.length == 2:
            final t = NthRootTemplate();
            _appendAst(a[0], t.index);
            _appendAst(a[1], t.radicand);
            emit(t);
          case 'abs' when a.length == 1:
            final t = AbsTemplate();
            _appendAst(a[0], t.arg);
            emit(t);
          case 'log' when a.length == 2:
            final t = LogBaseTemplate();
            _appendAst(a[1], t.base);
            _appendAst(a[0], t.arg);
            emit(t);
          case 'int' when a.length == 2 || a.length == 4:
            final t = IntegralTemplate(varItems: []);
            _appendAst(a[0], t.body);
            _appendAst(a[1], t.variable);
            if (a.length == 4) {
              _appendAst(a[2], t.lo);
              _appendAst(a[3], t.hi);
            }
            emit(t);
          case 'diff' when a.length == 2 || a.length == 3:
            final t = DerivativeTemplate(varItems: []);
            _appendAst(a[0], t.body);
            _appendAst(a[1], t.variable);
            if (a.length == 3) _appendAst(a[2], t.at);
            emit(t);
          case 'lim' when a.length >= 3:
            final t = LimitTemplate(varItems: []);
            _appendAst(a[0], t.body);
            _appendAst(a[1], t.variable);
            _appendAst(a[2], t.target);
            emit(t);
          case ('sum' || 'prod') when a.length == 4:
            final t = SeriesTemplate(isProd: f == 'prod', varItems: []);
            _appendAst(a[0], t.body);
            _appendAst(a[1], t.variable);
            _appendAst(a[2], t.lo);
            _appendAst(a[3], t.hi);
            emit(t);
          default:
            emit(MathToken('$f(', atomic: true));
            for (var i = 0; i < a.length; i++) {
              if (i > 0) emit(const MathToken(','));
              _appendAst(a[i], target);
            }
            emit(const MathToken(')'));
        }
      case Bin(op: final o, left: final l, right: final r):
        if (o == '/') {
          final t = FracTemplate();
          _appendAst(l, t.num);
          _appendAst(r, t.den);
          emit(t);
        } else if (o == '^') {
          final t = PowTemplate();
          _appendAst(l, t.base, 6);
          _appendAst(r, t.exp);
          emit(t);
        } else {
          final p = o == '*' ? 3 : 1;
          void inner(MathSlot s) {
            _appendAst(l, s, p);
            s.items.add(MathToken(o, atomic: true));
            _appendAst(r, s, p + 1);
          }

          if (p < parentPrec) {
            emitParens(inner);
          } else {
            inner(target);
          }
        }
    }
  }
}
