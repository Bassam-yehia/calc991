/// One key on the scientific calculator keypad.
enum KeyKind { input, action, shift, alpha }

class KeyDef {
  final String label;
  final String? shiftLabel;
  final String? alphaLabel;
  /// Text inserted into the expression (input keys).
  final String insert;
  final String? shiftInsert;
  final String? alphaInsert;
  /// Action id handled by CalculatorState.onAction (action keys).
  final String? action;
  final KeyKind kind;
  final bool dark; // number keys are drawn lighter, function keys darker

  const KeyDef(
    this.label, {
    this.shiftLabel,
    this.alphaLabel,
    String? insert,
    this.shiftInsert,
    this.alphaInsert,
    this.action,
    this.kind = KeyKind.input,
    this.dark = true,
  }) : insert = insert ?? label;
}
