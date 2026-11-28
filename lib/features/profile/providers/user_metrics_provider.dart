import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../calculator/domain/fitness_calculator.dart';
import '../../calculator/domain/fitness_enums.dart';
import '../../calculator/domain/fitness_metrics_result.dart';

class UserProfileMetricsState {
  final String displayName;
  final FitnessMetricsInput input;
  final FitnessMetricsResult result;

  const UserProfileMetricsState({
    required this.displayName,
    required this.input,
    required this.result,
  });
}

class UserMetricsNotifier extends Notifier<UserProfileMetricsState> {
  @override
  UserProfileMetricsState build() {
    const defaultInput = FitnessMetricsInput(
      sex: BiologicalSex.male,
      ageYears: 21,
      heightCm: 168.0,
      weightKg: 76.5,
      activityLevel: ActivityLevel.moderatelyActive,
      goal: FitnessGoal.weightLoss,
    );

    return UserProfileMetricsState(
      displayName: 'Gabrielle',
      input: defaultInput,
      result: FitnessCalculator.evaluate(defaultInput),
    );
  }

  String? updateMetrics({
    String? displayName,
    required BiologicalSex sex,
    required int ageYears,
    required double heightCm,
    required double weightKg,
    required ActivityLevel activityLevel,
    required FitnessGoal goal,
  }) {
    final newInput = FitnessMetricsInput(
      sex: sex,
      ageYears: ageYears,
      heightCm: heightCm,
      weightKg: weightKg,
      activityLevel: activityLevel,
      goal: goal,
    );

    try {
      final evaluated = FitnessCalculator.evaluate(newInput);
      state = UserProfileMetricsState(
        displayName: (displayName != null && displayName.trim().isNotEmpty)
            ? displayName.trim()
            : state.displayName,
        input: newInput,
        result: evaluated,
      );
      return null; // No validation error
    } on ArgumentError catch (e) {
      return e.message?.toString() ?? 'Invalid metric values provided.';
    }
  }
}

final userMetricsProvider =
    NotifierProvider<UserMetricsNotifier, UserProfileMetricsState>(
  UserMetricsNotifier.new,
);