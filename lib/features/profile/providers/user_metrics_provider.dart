import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../calculator/domain/fitness_calculator.dart';
import '../../calculator/domain/fitness_enums.dart';
import '../../calculator/domain/fitness_metrics_result.dart';
import '../data/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return ProfileRepository(client);
});

class UserProfileMetricsState {
  final String displayName;
  final FitnessMetricsInput input;
  final FitnessMetricsResult result;
  final bool isSyncing;
  final String? lastSyncedLabel;

  const UserProfileMetricsState({
    required this.displayName,
    required this.input,
    required this.result,
    this.isSyncing = false,
    this.lastSyncedLabel,
  });

  UserProfileMetricsState copyWith({
    String? displayName,
    FitnessMetricsInput? input,
    FitnessMetricsResult? result,
    bool? isSyncing,
    String? lastSyncedLabel,
  }) {
    return UserProfileMetricsState(
      displayName: displayName ?? this.displayName,
      input: input ?? this.input,
      result: result ?? this.result,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedLabel: lastSyncedLabel ?? this.lastSyncedLabel,
    );
  }
}

class UserMetricsNotifier extends Notifier<UserProfileMetricsState> {
  @override
  UserProfileMetricsState build() {
    ref.watch(authStateStreamProvider);

    const defaultInput = FitnessMetricsInput(
      sex: BiologicalSex.male,
      ageYears: 21,
      heightCm: 168.0,
      weightKg: 76.5,
      activityLevel: ActivityLevel.moderatelyActive,
      goal: FitnessGoal.weightLoss,
    );

    Future.microtask(_loadFromCloud);

    return UserProfileMetricsState(
      displayName: 'Athlete',
      input: defaultInput,
      result: FitnessCalculator.evaluate(defaultInput),
    );
  }

  Future<void> _loadFromCloud() async {
    final repo = ref.read(profileRepositoryProvider);
    try {
      final cloud = await repo.fetchCurrentUserProfile();
      if (cloud == null) return;

      // Preserve saved targets if present; only evaluate if needed
      final evaluated = FitnessCalculator.evaluate(cloud.input);
      state = state.copyWith(
        displayName: cloud.displayName,
        input: cloud.input,
        result: evaluated,
        lastSyncedLabel: 'Synced with Supabase',
      );
    } catch (_) {
      // Keep local calculated defaults if offline or still initializing
    }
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
      state = state.copyWith(
        displayName: (displayName != null && displayName.trim().isNotEmpty)
            ? displayName.trim()
            : state.displayName,
        input: newInput,
        result: evaluated,
      );
      return null;
    } on ArgumentError catch (e) {
      return e.message?.toString() ?? 'Invalid metric values provided.';
    }
  }

  /// Updates the displayed/current weight from Progress weight logs without
  /// recalculating or overwriting the fixed daily targets.
  void updateWeightOnly(double newWeightKg) {
    if (newWeightKg <= 0) return;

    final updatedInput = FitnessMetricsInput(
      sex: state.input.sex,
      ageYears: state.input.ageYears,
      heightCm: state.input.heightCm,
      weightKg: newWeightKg,
      activityLevel: state.input.activityLevel,
      goal: state.input.goal,
    );

    state = state.copyWith(
      input: updatedInput,
      result: state.result, // Keep calculated targets fixed until recalculated
    );
  }

  Future<String?> saveCurrentToCloud() async {
    state = state.copyWith(isSyncing: true);
    try {
      final recalculated = FitnessCalculator.evaluate(state.input);
      await ref.read(profileRepositoryProvider).saveProfileAndGoals(
            displayName: state.displayName,
            input: state.input,
            result: recalculated,
          );
      state = state.copyWith(
        result: recalculated,
        isSyncing: false,
        lastSyncedLabel: 'Saved to Supabase',
      );
      return null;
    } catch (e) {
      state = state.copyWith(isSyncing: false);
      return e.toString().replaceFirst('Exception: ', '');
    }
  }
}

final userMetricsProvider =
    NotifierProvider<UserMetricsNotifier, UserProfileMetricsState>(
  UserMetricsNotifier.new,
);