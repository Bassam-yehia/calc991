class HistoryEntry {
  final String expression;
  final String expressionLatex;
  final String resultText;
  final String resultLatex;
  final DateTime time;

  HistoryEntry(
    this.expression,
    this.resultText,
    this.resultLatex, [
    DateTime? time,
    String? expressionLatex,
  ])  : time = time ?? DateTime.now(),
        expressionLatex = expressionLatex ?? expression;

  Map<String, dynamic> toJson() => {
        'e': expression,
        'el': expressionLatex,
        'r': resultText,
        'l': resultLatex,
        't': time.toIso8601String(),
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> j) => HistoryEntry(
        j['e'] as String,
        j['r'] as String,
        j['l'] as String,
        DateTime.parse(j['t'] as String),
        j['el'] as String?,
      );
}
