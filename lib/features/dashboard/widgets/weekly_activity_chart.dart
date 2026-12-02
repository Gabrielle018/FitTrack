import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/ft_card.dart';
import '../providers/dashboard_demo_provider.dart';

class WeeklyActivityChart extends StatelessWidget {
  final List<DailyActivityDay> days;

  const WeeklyActivityChart({super.key, required this.days});

  @override
  Widget build(BuildContext context) {
    final completedCount = days.where((d) => d.completedWorkout).length;

    return FtCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Weekly Consistency',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                '$completedCount / ${days.length} workouts',
                style: const TextStyle(
                  color: AppColors.primaryAccent,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 110,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, animValue, _) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: days.map((day) {
                    final targetHeightFactor =
                        (day.completionRatio.clamp(0.12, 1.0)) * animValue;

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor:
                                      targetHeightFactor.clamp(0.06, 1.0),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 240),
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: day.completedWorkout
                                          ? AppColors.primaryAccent
                                          : AppColors.secondaryBackground,
                                      borderRadius: BorderRadius.circular(8),
                                      border: day.completedWorkout
                                          ? null
                                          : Border.all(
                                              color: AppColors.cardBorder),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              day.dayLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: day.completedWorkout
                                    ? AppColors.primaryText
                                    : AppColors.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}