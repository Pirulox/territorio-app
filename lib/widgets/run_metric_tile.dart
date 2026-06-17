import 'package:flutter/material.dart';
import '../app/theme.dart';

class RunMetricTile extends StatelessWidget {
  const RunMetricTile({
    super.key,
    required this.value,
    required this.label,
    this.valueColor = TerritorioColors.textPrimary,
  });

  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: valueColor,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label.toUpperCase(),
          style: textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: TerritorioColors.textSecondary,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }
}
