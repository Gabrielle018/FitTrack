import 'package:supabase_flutter/supabase_flutter.dart';
import '../../calculator/domain/fitness_enums.dart';
import '../../calculator/domain/fitness_metrics_result.dart';

class CloudProfileData {
  final String displayName;
  final FitnessMetricsInput input;
  final FitnessMetricsResult? savedResult;

  const CloudProfileData({
    required this.displayName,
    required this.input,
    this.savedResult,
  });
}

class ProfileRepository {
  final SupabaseClient _client;

  ProfileRepository(this._client);

  static String _sexToDb(BiologicalSex sex) =>
      sex == BiologicalSex.male ? 'male' : 'female';

  static BiologicalSex _sexFromDb(String? value) =>
      value == 'female' ? BiologicalSex.female : BiologicalSex.male;

  static String _activityToDb(ActivityLevel level) => switch (level) {
        ActivityLevel.sedentary => 'sedentary',
        ActivityLevel.lightlyActive => 'lightly_active',
        ActivityLevel.moderatelyActive => 'moderately_active',
        ActivityLevel.veryActive => 'very_active',
        ActivityLevel.extraActive => 'extra_active',
      };

  static ActivityLevel _activityFromDb(String? value) => switch (value) {
        'sedentary' => ActivityLevel.sedentary,
        'lightly_active' => ActivityLevel.lightlyActive,
        'very_active' => ActivityLevel.veryActive,
        'extra_active' => ActivityLevel.extraActive,
        _ => ActivityLevel.moderatelyActive,
      };

  static String _goalToDb(FitnessGoal goal) => switch (goal) {
        FitnessGoal.weightLoss => 'weight_loss',
        FitnessGoal.maintenance => 'maintenance',
        FitnessGoal.weightGain => 'weight_gain',
      };

  static FitnessGoal _goalFromDb(String? value) => switch (value) {
        'weight_loss' => FitnessGoal.weightLoss,
        'weight_gain' => FitnessGoal.weightGain,
        _ => FitnessGoal.maintenance,
      };

  Future<CloudProfileData?> fetchCurrentUserProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final profileRow = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (profileRow == null) return null;

    final goalRow = await _client
        .from('user_goals')
        .select()
        .eq('user_id', user.id)
        .maybeSingle();

    final input = FitnessMetricsInput(
      sex: _sexFromDb(profileRow['sex'] as String?),
      ageYears: (profileRow['age_years'] as num?)?.toInt() ?? 21,
      heightCm: (profileRow['height_cm'] as num?)?.toDouble() ?? 168.0,
      weightKg: (profileRow['current_weight_kg'] as num?)?.toDouble() ?? 70.0,
      activityLevel: _activityFromDb(profileRow['activity_level'] as String?),
      goal: _goalFromDb(goalRow?['goal_type'] as String?),
    );

    FitnessMetricsResult? savedResult;
    if (goalRow != null) {
      savedResult = FitnessMetricsResult(
        bmi: 0,
        bmiCategory: '',
        bmr: 0,
        tdee: 0,
        recommendedCalories: (goalRow['target_calories'] as num?)?.toInt() ?? 2200,
        safetyFloorApplied: false,
        macros: MacroTargets(
          proteinGrams: (goalRow['protein_g'] as num?)?.toInt() ?? 140,
          carbsGrams: (goalRow['carbs_g'] as num?)?.toInt() ?? 230,
          fatGrams: (goalRow['fat_g'] as num?)?.toInt() ?? 65,
        ),
        recommendedWaterMl: (goalRow['water_ml'] as num?)?.toInt() ?? 2500,
      );
    }

    return CloudProfileData(
      displayName: (profileRow['display_name'] as String?) ?? 'Athlete',
      input: input,
      savedResult: savedResult,
    );
  }

  Future<void> saveProfileAndGoals({
    required String displayName,
    required FitnessMetricsInput input,
    required FitnessMetricsResult result,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to save profile data.');
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();

    await _client.from('profiles').upsert({
      'id': user.id,
      'display_name': displayName.trim(),
      'sex': _sexToDb(input.sex),
      'age_years': input.ageYears,
      'height_cm': double.parse(input.heightCm.toStringAsFixed(1)),
      'current_weight_kg': double.parse(input.weightKg.toStringAsFixed(1)),
      'activity_level': _activityToDb(input.activityLevel),
      'updated_at': nowIso,
    });

    await _client.from('user_goals').upsert({
      'user_id': user.id,
      'goal_type': _goalToDb(input.goal),
      'target_calories': result.recommendedCalories,
      'protein_g': result.macros.proteinGrams,
      'carbs_g': result.macros.carbsGrams,
      'fat_g': result.macros.fatGrams,
      'water_ml': result.recommendedWaterMl,
      'updated_at': nowIso,
    });
  }
}