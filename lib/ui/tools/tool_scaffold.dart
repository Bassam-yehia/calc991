import 'package:flutter/material.dart';

/// Shared scaffold: inputs on top, monospace output below.
class ToolScaffold extends StatelessWidget {
  final String title;
  final List<Widget> inputs;
  final String output;
  const ToolScaffold({super.key, required this.title, required this.inputs, required this.output});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          ...inputs,
          const SizedBox(height: 16),
          SelectableText(output, style: const TextStyle(fontFamily: 'monospace', fontSize: 18)),
        ]),
      );
}

List<double> parseNums(String s) => s
    .split(RegExp(r'[\s,;]+'))
    .where((e) => e.isNotEmpty)
    .map(double.parse)
    .toList();
