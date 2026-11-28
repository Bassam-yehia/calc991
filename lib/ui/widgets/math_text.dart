import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

/// Natural textbook display: renders LaTeX, falls back to plain text if the
/// TeX cannot be parsed.
class MathText extends StatelessWidget {
  final String latex;
  final String fallback;
  final double size;
  final Color? color;
  const MathText(this.latex, {super.key, String? fallback, this.size = 24, this.color})
      : fallback = fallback ?? latex;

  @override
  Widget build(BuildContext context) {
    return Math.tex(
      latex,
      textStyle: TextStyle(fontSize: size, color: color ?? Theme.of(context).colorScheme.onSurface),
      onErrorFallback: (_) => Text(fallback, style: TextStyle(fontSize: size, color: color)),
    );
  }
}
