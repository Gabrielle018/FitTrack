import 'fitness_enums.dart';
import 'fitness_metrics_result.dart';

/// Deterministic, validated fitness calculation engine.
/// Never delegates numerical physiological math to AI.
class FitnessCalculator {
  FitnessCalculator._();

  static const int minAge = 13;
  static const int maxAge = 100;
  static const double minHeightCm = 100.0;
  static const double maxHeightCm = 250.0;
  static const double minWeightKg = 30.0;
  static const double maxWeightKg = 350.0;

  static const int maleMinimumSafeCalories = 1500;
  static const int femaleMinimumSafeCalories = 1200;

  static void validateInput(FitnessMetricsInput input) {
    if (input.ageYears < minAge || input.ageYears > maxAge) {
      throw ArgumentError('Age must be between $minAge and $maxAge years.');
    }
    if (!input.heightCm.isFinite ||
        input.heightCm < minHeightCm ||
        input.heightCm > maxHeightCm) {
      throw ArgumentError(
        'Height must be between ${minHeightCm.toInt()} cm and ${maxHeightCm.toInt()} cm.',
      );
    }
    if (!input.weightKg.isFinite ||
        input.weightKg < minWeightKg ||
        input.weightKg > maxWeightKg) {
      throw ArgumentError(
        'Weight must be between ${minWeightKg.toInt()} kg and ${maxWeightKg.toInt()} kg.',
      );
    }
  }

  /// BMI = weight (kg) / (height (m))^2
  static double calculateBmi({
    required double weightKg,
    required double heightCm,
  }) {
    final heightMeters = heightCm / 100.0;
    return weightKg / (heightMeters * heightMeters);
  }

  static String classifyBmi(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25.0) return 'Normal Range';
    if (bmi < 30.0) return 'Overweight';
    return 'Obesity Range';
  }

  /// Mifflin-St Jeor BMR Equation
  /// Male:   10W + 6.25H - 5A + 5
  /// Female: 10W + 6.25H - 5A - 161
  static double calculateBmr({
    required BiologicalSex sex,
    required double weightKg,
    required double heightCm,
    required int ageYears,
  }) {
    final base = (10.0 * weightKg) + (6.25 * heightCm) - (5.0 * ageYears);
    return sex == BiologicalSex.male ? base + 5.0 : base - 161.0;
  }

  /// TDEE = BMR * Activity Factor
  static double calculateTdee({
    required double bmr,
    required ActivityLevel activityLevel,
  }) {
    return bmr * activityLevel.multiplier;
  }

  static ({int calories, bool floorApplied}) calculateTargetCalories({
    required double tdee,
    required FitnessGoal goal,
    required BiologicalSex sex,
  }) {
    final safetyFloor = sex == BiologicalSex.male
        ? maleMinimumSafeCalories
        : femaleMinimumSafeCalories;

    switch (goal) {
      case FitnessGoal.weightLoss:
        // Use a moderate 500 kcal deficit capped at 20% of TDEE for smaller frames
        final maxDeficit = (tdee * 0.20).round();
        final deficit = maxDeficit < 500 ? maxDeficit : 500;
        final rawTarget = (tdee - deficit).round();
        if (rawTarget < safetyFloor) {
          return (calories: safetyFloor, floorApplied: true);
        }
        return (calories: rawTarget, floorApplied: false);

      case FitnessGoal.maintenance:
        return (calories: tdee.round(), floorApplied: false);

      case FitnessGoal.weightGain:
        // Controlled +300 kcal lean surplus
        return (calories: (tdee + 300).round(), floorApplied: false);
    }
  }

  static MacroTargets calculateMacros({
    required int targetCalories,
    required double weightKg,
    required FitnessGoal goal,
  }) {
    final proteinPerKg = switch (goal) {
      FitnessGoal.weightLoss => 2.0,
      FitnessGoal.maintenance => 1.6,
      FitnessGoal.weightGain => 1.8,
    };

    final proteinGrams = (weightKg * proteinPerKg).round();
    final fatGrams = (weightKg * 0.8).round().clamp(35, 160);

    final proteinCalories = proteinGrams * 4;
    final fatCalories = fatGrams * 9;
    final remainingCalories =
        (targetCalories - proteinCalories - fatCalories).clamp(200, 5000);
    final carbsGrams = (remainingCalories / 4.0).round();

    return MacroTargets(
      proteinGrams: proteinGrams,
      carbsGrams: carbsGrams,
      fatGrams: fatGrams,
    );
  }

  static FitnessMetricsResult evaluate(FitnessMetricsInput input) {
    validateInput(input);

    final bmi = calculateBmi(
      weightKg: input.weightKg,
      heightCm: input.heightCm,
    );
    final bmr = calculateBmr(
      sex: input.sex,
      weightKg: input.weightKg,
      heightCm: input.heightCm,
      ageYears: input.ageYears,
    );
    final tdee = calculateTdee(
      bmr: bmr,
      activityLevel: input.activityLevel,
    );
    final caloriePlan = calculateTargetCalories(
      tdee: tdee,
      goal: input.goal,
      sex: input.sex,
    );
    final macros = calculateMacros(
      targetCalories: caloriePlan.calories,
      weightKg: input.weightKg,
      goal: input.goal,
    );

    // Baseline hydration estimate: ~35 ml per kg body weight, rounded to nearest 250 ml
    final rawWaterMl = input.weightKg * 35.0;
    final recommendedWaterMl = ((rawWaterMl / 250.0).round() * 250).clamp(1500, 5000);

    return FitnessMetricsResult(
      bmi: bmi,
      bmiCategory: classifyBmi(bmi),
      bmr: bmr,
      tdee: tdee,
      recommendedCalories: caloriePlan.calories,
      safetyFloorApplied: caloriePlan.floorApplied,
      macros: macros,
      recommendedWaterMl: recommendedWaterMl,
    );
  }
}