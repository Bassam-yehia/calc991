import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../engine/constants.dart';
import '../../state/calculator_state.dart';

class ConstantsScreen extends StatefulWidget {
  const ConstantsScreen({super.key});

  @override
  State<ConstantsScreen> createState() => _ConstantsScreenState();
}

class _ConstantsScreenState extends State<ConstantsScreen> {
  String query = '';
  String selectedCat = 'All';

  @override
  Widget build(BuildContext context) {
    final categories = ['All', 'Universal', 'Electromagnetic', 'Atomic & Nuclear', 'Physico-Chemical', 'Adopted'];
    final filtered = physicalConstants.where((c) {
      if (selectedCat != 'All' && c.category != selectedCat) return false;
      if (query.trim().isEmpty) return true;
      final q = query.trim().toLowerCase();
      return c.name.toLowerCase().contains(q) || c.symbol.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text('Constants (${physicalConstants.length})')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              key: const ValueKey('const_search'),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search name or symbol...',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => query = v),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final cat in categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(cat),
                      selected: selectedCat == cat,
                      onSelected: (_) => setState(() => selectedCat = cat),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final c = filtered[i];
                return ListTile(
                  title: Text('${c.name} (${c.symbol})'),
                  subtitle: Text('${c.value} ${c.unit}'),
                  trailing: IconButton(
                    tooltip: 'Copy value',
                    icon: const Icon(Icons.copy, size: 18),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: c.value.toString()));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Copied ${c.symbol}')),
                      );
                    },
                  ),
                  onTap: () {
                    context.read<CalculatorState>().insertNumericValue(c.value);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Inserted ${c.symbol}')),
                    );
                    if (Navigator.canPop(context)) Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
