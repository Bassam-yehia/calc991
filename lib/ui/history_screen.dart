import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/calculator_state.dart';
import 'widgets/math_text.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<CalculatorState>();
    return Scaffold(
      appBar: AppBar(title: const Text('History'), actions: [
        IconButton(icon: const Icon(Icons.delete_outline), onPressed: s.clearHistory),
      ]),
      body: s.history.isEmpty
          ? const Center(child: Text('No calculations yet'))
          : ListView.separated(
              itemCount: s.history.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final e = s.history[i];
                return ListTile(
                  title: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: MathText(
                      e.expressionLatex,
                      fallback: e.expression,
                      size: 16,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: MathText(e.resultLatex, fallback: e.resultText, size: 20),
                      ),
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Copy result',
                        icon: const Icon(Icons.copy, size: 18),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: e.resultText));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Copied result')),
                          );
                        },
                      ),
                    ],
                  ),
                  onTap: () {
                    s.useHistory(e);
                    Navigator.pop(context);
                  },
                );
              },
            ),
    );
  }
}
