import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/ft_card.dart';
import '../../nutrition/providers/nutrition_provider.dart';
import '../../profile/providers/user_metrics_provider.dart';
import '../providers/dashboard_demo_provider.dart';
import '../widgets/ai_coach_banner.dart';
import '../widgets/calorie_summary_card.dart';
import '../widgets/water_tracker_card.dart';
import '../widgets/weekly_activity_chart.dart';

class DashboardScreen extends ConsumerWidget {
  final VoidCallback onNavigateToWorkout;
  final VoidCallback onNavigateToNutrition;
  final VoidCallback onNavigateToProgress;

  const DashboardScreen({
    super.key,
    required this.onNavigateToWorkout,
    required this.onNavigateToNutrition,
    required this.onNavigateToProgress,
  });

  void _showAiCoachPreviewSheet(BuildContext context, DashboardDemoState data) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.secondaryBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final proteinGap =
            (data.proteinTargetG - data.proteinConsumedG).clamp(0, 999);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.primaryAccent,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'FitTrack AI Coach (Module 8 Preview)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Based on today\'s intake (${data.caloriesConsumed}/${data.calorieTarget} kcal, ${data.proteinConsumedG}g/${data.proteinTargetG}g protein):',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              FtCard(
                backgroundColor: AppColors.cardBackground,
                child: Text(
                  '• Nutrition check: You have ${data.remainingCalories} kcal and ${proteinGap}g protein remaining. A lean protein meal (e.g., chicken breast or eggs with steamed rice) fits cleanly within your daily target.\n'
                  '• Training check: ${data.todayWorkoutTitle} is halfway logged (${data.completedExercises}/${data.totalExercises} exercises).',
                  style: const TextStyle(
                    color: AppColors.primaryText,
                    height: 1.45,
                    fontSize: 13.5,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Note: Live OpenAI + Supabase Edge Function coaching will be connected in Phase 9.',
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demoData = ref.watch(dashboardDemoProvider);
    final metrics = ref.watch(userMetricsProvider);
    final nutrition = ref.watch(nutritionProvider);
    final nutritionNotifier = ref.read(nutritionProvider.notifier);

    final isLiveSynced = nutrition.foodLogs.isNotEmpty ||
        nutrition.waterLogs.isNotEmpty ||
        metrics.lastSyncedLabel != null;

    final resolvedName =
        metrics.displayName.isNotEmpty && metrics.displayName != 'Athlete'
            ? metrics.displayName
            : demoData.userName;

    final liveData = demoData.copyWith(
      userName: resolvedName,
      currentWeightKg: metrics.input.weightKg,
      calorieTarget: metrics.result.recommendedCalories,
      proteinTargetG: metrics.result.macros.proteinGrams,
      carbsTargetG: metrics.result.macros.carbsGrams,
      fatTargetG: metrics.result.macros.fatGrams,
      caloriesConsumed: nutrition.totalCalories.round(),
      proteinConsumedG: nutrition.totalProteinG.round(),
      carbsConsumedG: nutrition.totalCarbsG.round(),
      fatConsumedG: nutrition.totalFatG.round(),
      waterConsumedMl: nutrition.totalWaterMl,
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                // Top Header + Live/Demo Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome back, ${liveData.userName}',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Today\'s fitness overview',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: (isLiveSynced
                                ? AppColors.primaryAccent
                                : AppColors.warning)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: (isLiveSynced
                                  ? AppColors.primaryAccent
                                  : AppColors.warning)
                              .withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        isLiveSynced ? 'Live Sync' : 'Demo Data',
                        style: TextStyle(
                          color: isLiveSynced
                              ? AppColors.primaryAccent
                              : AppColors.warning,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Quick Status Strip (Weight & Workout Progress)
                Row(
                  children: [
                    Expanded(
                      child: FtCard(
                        onTap: onNavigateToProgress,
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Current Weight',
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  liveData.currentWeightKg.toStringAsFixed(1),
                                  style: const TextStyle(
                                    color: AppColors.primaryText,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Text(
                                  'kg',
                                  style: TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FtCard(
                        onTap: onNavigateToWorkout,
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Today\'s Session',
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  '${liveData.completedExercises}/${liveData.totalExercises}',
                                  style: const TextStyle(
                                    color: AppColors.primaryAccent,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  'exercises',
                                  style: TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // AI Coach Entry Point
                AiCoachBanner(
                  onOpenCoach: () =>
                      _showAiCoachPreviewSheet(context, liveData),
                ),
                const SizedBox(height: 14),

                // Calorie & Macronutrient Card (Live Nutrition + Profile Targets)
                GestureDetector(
                  onTap: onNavigateToNutrition,
                  child: CalorieSummaryCard(data: liveData),
                ),
                const SizedBox(height: 14),

                // Today's Workout Card
                FtCard(
                  onTap: onNavigateToWorkout,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.secondaryBackground,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.fitness_center_rounded,
                          color: AppColors.primaryAccent,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              liveData.todayWorkoutTitle,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              liveData.todayWorkoutFocus,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16,
                        color: AppColors.secondaryText,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Interactive Water Tracker (Synced with Supabase water_logs)
                WaterTrackerCard(
                  consumedMl: nutrition.totalWaterMl,
                  targetMl: liveData.waterTargetMl,
                  onAddCup: () => nutritionNotifier.logWater(250),
                  onRemoveCup: () => nutritionNotifier.removeLatestWaterLog(),
                ),
                const SizedBox(height: 14),

                // Weekly Consistency Chart
                WeeklyActivityChart(days: liveData.weeklyActivity),
              ],
            ),
          ),
        ),
      ),
    );
  }
}