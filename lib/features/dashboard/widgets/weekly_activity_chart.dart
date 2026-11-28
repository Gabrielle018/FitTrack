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
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: days.map((day) {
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
                              heightFactor: day.completionRatio.clamp(0.12, 1.0),
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: day.completedWorkout
                                      ? AppColors.primaryAccent
                                      : AppColors.secondaryBackground,
                                  borderRadius: BorderRadius.circular(8),
                                  border: day.completedWorkout
                                      ? null
                                      : Border.all(color: AppColors.cardBorder),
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
            ),
          ),
        ],
      ),
    );
  }
}