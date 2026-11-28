import 'package:flutter_riverpod/flutter_riverpod.dart';

class DailyActivityDay {
  final String dayLabel;
  final double completionRatio; // 0.0 to 1.0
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

  int get remainingCalories => (calorieTarget - caloriesConsumed).clamp(0, 99999);

  DashboardDemoState copyWith({
    int? waterConsumedMl,
  }) {
    return DashboardDemoState(
      userName: userName,
      currentWeightKg: currentWeightKg,
      calorieTarget: calorieTarget,
      caloriesConsumed: caloriesConsumed,
      proteinConsumedG: proteinConsumedG,
      proteinTargetG: proteinTargetG,
      carbsConsumedG: carbsConsumedG,
      carbsTargetG: carbsTargetG,
      fatConsumedG: fatConsumedG,
      fatTargetG: fatTargetG,
      waterConsumedMl: waterConsumedMl ?? this.waterConsumedMl,
      waterTargetMl: waterTargetMl,
      todayWorkoutTitle: todayWorkoutTitle,
      todayWorkoutFocus: todayWorkoutFocus,
      completedExercises: completedExercises,
      totalExercises: totalExercises,
      weeklyActivity: weeklyActivity,
    );
  }
}

class DashboardDemoNotifier extends Notifier<DashboardDemoState> {
  @override
  DashboardDemoState build() {
    return const DashboardDemoState(
      userName: 'Gabrielle',
      currentWeightKg: 76.5,
      calorieTarget: 2350,
      caloriesConsumed: 1680,
      proteinConsumedG: 132,
      proteinTargetG: 165,
      carbsConsumedG: 185,
      carbsTargetG: 250,
      fatConsumedG: 46,
      fatTargetG: 65,
      waterConsumedMl: 1750,
      waterTargetMl: 3000,
      todayWorkoutTitle: 'Upper Body Strength',
      todayWorkoutFocus: 'Chest, Back & Shoulders • ~55 min',
      completedExercises: 3,
      totalExercises: 6,
      weeklyActivity: [
        DailyActivityDay(dayLabel: 'M', completionRatio: 0.90, completedWorkout: true),
        DailyActivityDay(dayLabel: 'T', completionRatio: 0.75, completedWorkout: true),
        DailyActivityDay(dayLabel: 'W', completionRatio: 0.35, completedWorkout: false),
        DailyActivityDay(dayLabel: 'T', completionRatio: 0.95, completedWorkout: true),
        DailyActivityDay(dayLabel: 'F', completionRatio: 0.85, completedWorkout: true),
        DailyActivityDay(dayLabel: 'S', completionRatio: 0.60, completedWorkout: true),
        DailyActivityDay(dayLabel: 'S', completionRatio: 0.20, completedWorkout: false),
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