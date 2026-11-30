import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../profile/providers/user_metrics_provider.dart';

class DailyActivityDay {
  final String dayLabel;
  final double completionRatio;
  final bool completedWorkout;

  const DailyActivityDay({
    required this.dayLabel,
    required this.completionRatio,
    required this.completedWorkout,
  });
}

class DashboardDemoState {
  final String userName;
  final double currentWeightKg;
  final int calorieTarget;
  final int caloriesConsumed;
  final int proteinConsumedG;
  final int proteinTargetG;
  final int carbsConsumedG;
  final int carbsTargetG;
  final int fatConsumedG;
  final int fatTargetG;
  final int waterConsumedMl;
  final int waterTargetMl;
  final String todayWorkoutTitle;
  final String todayWorkoutFocus;
  final int completedExercises;
  final int totalExercises;
  final List<DailyActivityDay> weeklyActivity;

  const DashboardDemoState({
    required this.userName,
    required this.currentWeightKg,
    required this.calorieTarget,
    required this.caloriesConsumed,
    required this.proteinConsumedG,
    required this.proteinTargetG,
    required this.carbsConsumedG,
    required this.carbsTargetG,
    required this.fatConsumedG,
    required this.fatTargetG,
    required this.waterConsumedMl,
    required this.waterTargetMl,
    required this.todayWorkoutTitle,
    required this.todayWorkoutFocus,
    required this.completedExercises,
    required this.totalExercises,
    required this.weeklyActivity,
  });

  int get remainingCalories =>
      (calorieTarget - caloriesConsumed).clamp(0, 99999);

  DashboardDemoState copyWith({
    String? userName,
    double? currentWeightKg,
    int? calorieTarget,
    int? caloriesConsumed,
    int? proteinConsumedG,
    int? proteinTargetG,
    int? carbsConsumedG,
    int? carbsTargetG,
    int? fatConsumedG,
    int? fatTargetG,
    int? waterConsumedMl,
    int? waterTargetMl,
    String? todayWorkoutTitle,
    String? todayWorkoutFocus,
    int? completedExercises,
    int? totalExercises,
    List<DailyActivityDay>? weeklyActivity,
  }) {
    return DashboardDemoState(
      userName: userName ?? this.userName,
      currentWeightKg: currentWeightKg ?? this.currentWeightKg,
      calorieTarget: calorieTarget ?? this.calorieTarget,
      caloriesConsumed: caloriesConsumed ?? this.caloriesConsumed,
      proteinConsumedG: proteinConsumedG ?? this.proteinConsumedG,
      proteinTargetG: proteinTargetG ?? this.proteinTargetG,
      carbsConsumedG: carbsConsumedG ?? this.carbsConsumedG,
      carbsTargetG: carbsTargetG ?? this.carbsTargetG,
      fatConsumedG: fatConsumedG ?? this.fatConsumedG,
      fatTargetG: fatTargetG ?? this.fatTargetG,
      waterConsumedMl: waterConsumedMl ?? this.waterConsumedMl,
      waterTargetMl: waterTargetMl ?? this.waterTargetMl,
      todayWorkoutTitle: todayWorkoutTitle ?? this.todayWorkoutTitle,
      todayWorkoutFocus: todayWorkoutFocus ?? this.todayWorkoutFocus,
      completedExercises: completedExercises ?? this.completedExercises,
      totalExercises: totalExercises ?? this.totalExercises,
      weeklyActivity: weeklyActivity ?? this.weeklyActivity,
    );
  }
}

class DashboardDemoNotifier extends Notifier<DashboardDemoState> {
  @override
  DashboardDemoState build() {
    final metrics = ref.watch(userMetricsProvider);

    return DashboardDemoState(
      userName: metrics.displayName,
      currentWeightKg: metrics.input.weightKg,
      calorieTarget: metrics.result.recommendedCalories,
      caloriesConsumed: 1680,
      proteinConsumedG: 132,
      proteinTargetG: metrics.result.macros.proteinGrams,
      carbsConsumedG: 185,
      carbsTargetG: metrics.result.macros.carbsGrams,
      fatConsumedG: 46,
      fatTargetG: metrics.result.macros.fatGrams,
      waterConsumedMl: 1750,
      waterTargetMl: metrics.result.recommendedWaterMl,
      todayWorkoutTitle: 'Upper Body Strength',
      todayWorkoutFocus: 'Chest, Back & Shoulders • ~55 min',
      completedExercises: 3,
      totalExercises: 6,
      weeklyActivity: const [
        DailyActivityDay(
          dayLabel: 'M',
          completionRatio: 0.90,
          completedWorkout: true,
        ),
        DailyActivityDay(
          dayLabel: 'T',
          completionRatio: 0.75,
          completedWorkout: true,
        ),
        DailyActivityDay(
          dayLabel: 'W',
          completionRatio: 0.35,
          completedWorkout: false,
        ),
        DailyActivityDay(
          dayLabel: 'T',
          completionRatio: 0.95,
          completedWorkout: true,
        ),
        DailyActivityDay(
          dayLabel: 'F',
          completionRatio: 0.85,
          completedWorkout: true,
        ),
        DailyActivityDay(
          dayLabel: 'S',
          completionRatio: 0.60,
          completedWorkout: true,
        ),
        DailyActivityDay(
          dayLabel: 'S',
          completionRatio: 0.20,
          completedWorkout: false,
        ),
      ],
    );
  }

  void addWater(int deltaMl) {
    final updated = (state.waterConsumedMl + deltaMl).clamp(0, 8000);
    state = state.copyWith(waterConsumedMl: updated);
  }
}

final dashboardDemoProvider =
    NotifierProvider<DashboardDemoNotifier, DashboardDemoState>(
  DashboardDemoNotifier.new,
);