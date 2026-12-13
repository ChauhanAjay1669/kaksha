import 'package:flutter/material.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/kaksha_card.dart';

class _InternalComponent {
  _InternalComponent({
    required this.name,
    required this.obtained,
    required this.max,
    required this.weightage,
  });

  String name;
  double obtained;
  double max;
  double weightage;
}

class InternalMarksScreen extends StatefulWidget {
  const InternalMarksScreen({super.key});

  @override
  State<InternalMarksScreen> createState() => _InternalMarksScreenState();
}

class _InternalMarksScreenState extends State<InternalMarksScreen> {
  final List<_InternalComponent> _items = [
    _InternalComponent(name: 'Mid-Sem Exam', obtained: 24, max: 30, weightage: 20),
    _InternalComponent(name: 'Assignments', obtained: 9, max: 10, weightage: 10),
    _InternalComponent(name: 'Lab / Quiz', obtained: 8, max: 10, weightage: 10),
  ];

  double get _totalWeighted {
    double sum = 0;
    for (final item in _items) {
      if (item.max <= 0) continue;
      sum += (item.obtained / item.max) * item.weightage;
    }
    return sum;
  }

  double get _totalWeightage =>
      _items.fold(0.0, (sum, item) => sum + item.weightage);

  @override
  Widget build(BuildContext context) {
    final tokens = context.kakshaColors;
    return Scaffold(
      appBar: AppBar(title: const Text('Internal Marks Calculator')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          setState(() {
            _items.add(_InternalComponent(
              name: 'Component ${_items.length + 1}',
              obtained: 0,
              max: 10,
              weightage: 10,
            ));
          });
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Component'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          KakshaCard(
            color: tokens.selectedBg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Weighted Internal Score',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  '${_totalWeighted.toStringAsFixed(2)} / ${_totalWeightage.toStringAsFixed(1)}',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Formula: Σ ((Obtained / Max Marks) × Weightage)',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ...List.generate(_items.length, (i) {
            final item = _items[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: KakshaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(item.name,
                            style: Theme.of(context).textTheme.titleMedium),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () => setState(() => _items.removeAt(i)),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            initialValue: item.obtained.toString(),
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Obtained'),
                            onChanged: (v) => setState(() {
                              item.obtained = (double.tryParse(v) ?? 0)
                                  .clamp(0, item.max);
                            }),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            initialValue: item.max.toString(),
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Max'),
                            onChanged: (v) => setState(() {
                              final m = double.tryParse(v) ?? 1;
                              item.max = m <= 0 ? 1 : m;
                            }),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            initialValue: item.weightage.toString(),
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Weight'),
                            onChanged: (v) => setState(() {
                              item.weightage =
                                  (double.tryParse(v) ?? 0).clamp(0, 100);
                            }),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
