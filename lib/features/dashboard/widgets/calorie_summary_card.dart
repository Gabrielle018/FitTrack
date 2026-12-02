import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/ft_card.dart';
import '../providers/dashboard_demo_provider.dart';

class CalorieSummaryCard extends StatelessWidget {
  final DashboardDemoState data;
  final int flowCycle;

  const CalorieSummaryCard({
    super.key,
    required this.data,
    this.flowCycle = 0,
  });

  @override
  Widget build(BuildContext context) {
    final targetRatio = data.calorieTarget > 0
        ? (data.caloriesConsumed / data.calorieTarget).clamp(0.0, 1.0)
        : 0.0;

    return FtCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Daily Energy & Macros',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.94, end: 1.0).animate(anim),
                      child: child,
                    ),
                  ),
                  child: Text(
                    '${data.remainingCalories} kcal left',
                    key: ValueKey<String>('${data.remainingCalories}-$flowCycle'),
                    style: const TextStyle(
                      color: AppColors.primaryAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.22),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: Text(
                  '${data.caloriesConsumed}',
                  key: ValueKey<String>('${data.caloriesConsumed}-$flowCycle'),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: 34,
                        color: AppColors.primaryText,
                      ),
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  '/ ${data.calorieTarget} kcal',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TweenAnimationBuilder<double>(
            key: ValueKey<String>('cal-bar-$flowCycle-$targetRatio'),
            tween: Tween<double>(begin: 0.0, end: targetRatio),
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutCubic,
            builder: (context, animatedValue, _) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: animatedValue,
                  minHeight: 10,
                  backgroundColor: AppColors.secondaryBackground,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primaryAccent,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _MacroColumn(
                  label: 'Protein',
                  consumed: data.proteinConsumedG,
                  target: data.proteinTargetG,
                  color: AppColors.proteinColor,
                  flowCycle: flowCycle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MacroColumn(
                  label: 'Carbs',
                  consumed: data.carbsConsumedG,
                  target: data.carbsTargetG,
                  color: AppColors.carbsColor,
                  flowCycle: flowCycle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MacroColumn(
                  label: 'Fat',
                  consumed: data.fatConsumedG,
                  target: data.fatTargetG,
                  color: AppColors.fatColor,
                  flowCycle: flowCycle,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MacroColumn extends StatelessWidget {
  final String label;
  final int consumed;
  final int target;
  final Color color;
  final int flowCycle;

  const _MacroColumn({
    required this.label,
    required this.consumed,
    required this.target,
    required this.color,
    required this.flowCycle,
  });

  @override
  Widget build(BuildContext context) {
    final ratio =
        target > 0 ? (consumed / target).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.secondaryBackground,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: child,
            ),
            child: Text(
              '${consumed}g',
              key: ValueKey<String>('$label-$consumed-$flowCycle'),
              style: const TextStyle(
                color: AppColors.primaryText,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          Text(
            'of ${target}g',
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            key: ValueKey<String>('macro-$label-$flowCycle-$ratio'),
            tween: Tween<double>(begin: 0.0, end: ratio),
            duration: const Duration(milliseconds: 680),
            curve: Curves.easeOutCubic,
            builder: (context, animatedRatio, _) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: animatedRatio,
                  minHeight: 5,
                  backgroundColor: AppColors.cardBackground,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}