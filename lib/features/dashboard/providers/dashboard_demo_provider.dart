import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../authentication/providers/auth_provider.dart';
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
  static const _labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  DashboardDemoState build() {
    ref.watch(authStateStreamProvider);
    final metrics = ref.watch(userMetricsProvider);

    Future.microtask(refreshWeeklyActivity);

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
      weeklyActivity: _buildEmptyWeek(),
    );
  }

  List<DailyActivityDay> _buildEmptyWeek() {
    return List.generate(
      7,
      (i) => DailyActivityDay(
        dayLabel: _labels[i],
        completionRatio: 0.14,
        completedWorkout: false,
      ),
    );
  }

  Future<void> refreshWeeklyActivity() async {
    final client = ref.read(supabaseClientProvider);
    final userId = client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      final rows = await client
          .from('workout_sessions')
          .select()
          .eq('user_id', userId);

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final monday = today.subtract(Duration(days: today.weekday - 1));
      final sunday = monday.add(const Duration(days: 6));

      final countsByDayIndex = <int, int>{for (int i = 0; i < 7; i++) i: 0};

      for (final r in (rows as List)) {
        final rawDate = (r['session_date'] ??
                r['workout_date'] ??
                r['logged_date'] ??
                r['created_at'] ??
                '')
            .toString();
        final parsed = DateTime.tryParse(rawDate);
        if (parsed == null) continue;

        final d = DateTime(parsed.year, parsed.month, parsed.day);
        if (d.isBefore(monday) || d.isAfter(sunday)) continue;

        final dayIdx = d.weekday - 1; // 0 = Mon ... 6 = Sun
        countsByDayIndex[dayIdx] = (countsByDayIndex[dayIdx] ?? 0) + 1;
      }

      final updatedDays = List.generate(7, (i) {
        final count = countsByDayIndex[i] ?? 0;
        final done = count > 0;
        final ratio = done ? (0.65 + (count - 1) * 0.18).clamp(0.65, 1.0) : 0.14;
        return DailyActivityDay(
          dayLabel: _labels[i],
          completionRatio: ratio,
          completedWorkout: done,
        );
      });

      state = state.copyWith(weeklyActivity: updatedDays);
    } catch (_) {
      // Keep current weeklyActivity state if query fails
    }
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