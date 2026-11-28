import 'fitness_enums.dart';

class FitnessMetricsInput {
  final BiologicalSex sex;
  final int ageYears;
  final double heightCm;
  final double weightKg;
  final ActivityLevel activityLevel;
  final FitnessGoal goal;

  const FitnessMetricsInput({
    required this.sex,
    required this.ageYears,
    required this.heightCm,
    required this.weightKg,
    required this.activityLevel,
    required this.goal,
  });
}

class MacroTargets {
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;

  const MacroTargets({
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
  });

  int get totalCaloriesFromMacros =>
      (proteinGrams * 4) + (carbsGrams * 4) + (fatGrams * 9);
}

class FitnessMetricsResult {
  final double bmi;
  final String bmiCategory;
  final double bmr;
  final double tdee;
  final int recommendedCalories;
  final bool safetyFloorApplied;
  final MacroTargets macros;
  final int recommendedWaterMl;

  const FitnessMetricsResult({
    required this.bmi,
    required this.bmiCategory,
    required this.bmr,
    required this.tdee,
    required this.recommendedCalories,
    required this.safetyFloorApplied,
    required this.macros,
    required this.recommendedWaterMl,
  });
}