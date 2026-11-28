library;

import 'package:exath_engine/exath_engine.dart' as exath;

bool _ready = false;

Future<void> ensureCasInitialized() async {
  if (_ready) return;
  await exath.ensureInitialized();
  _ready = true;
}

bool get isExathAvailable => _ready;

({bool isExpression, String? expression, double re, double im})? evalCasLine(
  String line, {
  int angleCode = 1,
}) {
  if (!_ready) return null;
  final mode = switch (angleCode) {
    0 => exath.AngleMode.deg,
    2 => exath.AngleMode.grad,
    _ => exath.AngleMode.rad,
  };
  final session = exath.ExathSession(angleMode: mode);
  try {
    final res = session.evalLine(line);
    return switch (res) {
      exath.ExpressionResult(:final expression) => (
          isExpression: true,
          expression: expression,
          re: 0.0,
          im: 0.0,
        ),
      exath.NumberResult(:final re, :final im) => (
          isExpression: false,
          expression: null,
          re: re,
          im: im,
        ),
    };
  } on exath.ExathException {
    return null;
  } finally {
    session.dispose();
  }
}
