import 'package:flutter_test/flutter_test.dart';
import 'package:fittrack_ai/features/calculator/domain/fitness_calculator.dart';
import 'package:fittrack_ai/features/calculator/domain/fitness_enums.dart';
import 'package:fittrack_ai/features/calculator/domain/fitness_metrics_result.dart';

void main() {
  group('FitnessCalculator', () {
    test('calculates BMI and category accurately', () {
      final bmi = FitnessCalculator.calculateBmi(
        weightKg: 76.5,
        heightCm: 168.0,
      );
      expect(bmi, closeTo(27.10, 0.01));
      expect(FitnessCalculator.classifyBmi(bmi), 'Overweight');
      expect(FitnessCalculator.classifyBmi(22.0), 'Normal Range');
    });

    test('calculates Mifflin-St Jeor BMR accurately for male and female', () {
      // Male: 10(76.5) + 6.25(168) - 5(21) + 5 = 765 + 1050 - 105 + 5 = 1715
      final maleBmr = FitnessCalculator.calculateBmr(
        sex: BiologicalSex.male,
        weightKg: 76.5,
        heightCm: 168.0,
        ageYears: 21,
      );
      expect(maleBmr, closeTo(1715.0, 0.01));

      // Female: 10(60) + 6.25(160) - 5(25) - 161 = 600 + 1000 - 125 - 161 = 1314
      final femaleBmr = FitnessCalculator.calculateBmr(
        sex: BiologicalSex.female,
        weightKg: 60.0,
        heightCm: 160.0,
        ageYears: 25,
      );
      expect(femaleBmr, closeTo(1314.0, 0.01));
    });

    test('applies safety floor when deficit would drop below minimum threshold', () {
      const input = FitnessMetricsInput(
        sex: BiologicalSex.female,
        ageYears: 30,
        heightCm: 152.0,
        weightKg: 48.0,
        activityLevel: ActivityLevel.sedentary,
        goal: FitnessGoal.weightLoss,
      );

      final result = FitnessCalculator.evaluate(input);
      expect(result.safetyFloorApplied, isTrue);
      expect(result.recommendedCalories, FitnessCalculator.femaleMinimumSafeCalories);
    });

    test('throws ArgumentError on out-of-range inputs', () {
      const invalidAge = FitnessMetricsInput(
        sex: BiologicalSex.male,
        ageYears: 8,
        heightCm: 170,
        weightKg: 70,
        activityLevel: ActivityLevel.moderatelyActive,
        goal: FitnessGoal.maintenance,
      );
      expect(() => FitnessCalculator.evaluate(invalidAge), throwsArgumentError);

      const invalidWeight = FitnessMetricsInput(
        sex: BiologicalSex.male,
        ageYears: 22,
        heightCm: 170,
        weightKg: -5,
        activityLevel: ActivityLevel.moderatelyActive,
        goal: FitnessGoal.maintenance,
      );
      expect(() => FitnessCalculator.evaluate(invalidWeight), throwsArgumentError);
    });
  });
}