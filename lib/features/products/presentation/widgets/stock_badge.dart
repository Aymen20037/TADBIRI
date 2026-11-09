import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// Pastille de stock : verte (correct), orange (faible), rouge (rupture).
class StockBadge extends StatelessWidget {
  const StockBadge({
    required this.quantity,
    required this.unit,
    required this.isLow,
    required this.isOut,
    super.key,
  });

  final String quantity;
  final String unit;
  final bool isLow;
  final bool isOut;

  @override
  Widget build(BuildContext context) {
    final color = isOut
        ? AppColors.error
        : (isLow ? AppColors.warning : AppColors.success);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Text(
        '$quantity $unit',
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
