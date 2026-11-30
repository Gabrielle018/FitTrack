import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../authentication/providers/auth_provider.dart';
import '../data/workout_repository.dart';
import '../domain/workout_models.dart';

final workoutRepositoryProvider = Provider<WorkoutRepository>((ref) {
  return WorkoutRepository(ref.watch(supabaseClientProvider));
});

final exerciseLibraryProvider = FutureProvider<List<ExerciseItem>>((ref) async {
  return ref.watch(workoutRepositoryProvider).fetchExercises();
});

class WorkoutState {
  final List<DraftWorkoutSet> activeSets;
  final List<WorkoutSessionLog> history;
  final bool isLoadingHistory;
  final bool isSaving;

  const WorkoutState({
    this.activeSets = const [],
    this.history = const [],
    this.isLoadingHistory = true,
    this.isSaving = false,
  });

  double get activeTotalVolumeKg =>
      activeSets.fold(0.0, (sum, item) => sum + item.volumeKg);

  WorkoutState copyWith({
    List<DraftWorkoutSet>? activeSets,
    List<WorkoutSessionLog>? history,
    bool? isLoadingHistory,
    bool? isSaving,
  }) {
    return WorkoutState(
      activeSets: activeSets ?? this.activeSets,
      history: history ?? this.history,
      isLoadingHistory: isLoadingHistory ?? this.isLoadingHistory,
      isSaving: isSaving ?? this.isSaving,
    );
  }
}

class WorkoutNotifier extends Notifier<WorkoutState> {
  @override
  WorkoutState build() {
    ref.watch(authStateStreamProvider);
    Future.microtask(refreshHistory);
    return const WorkoutState();
  }

  Future<void> refreshHistory() async {
    state = state.copyWith(isLoadingHistory: true);
    try {
      final sessions =
          await ref.read(workoutRepositoryProvider).fetchRecentSessions();
      state = state.copyWith(history: sessions, isLoadingHistory: false);
    } catch (_) {
      state = state.copyWith(isLoadingHistory: false);
    }
  }

  void addDraftSet({
    required ExerciseItem exercise,
    required int reps,
    required double weightKg,
  }) {
    final nextSetNumber = state.activeSets
            .where((s) => s.exercise.id == exercise.id)
            .length +
        1;

    final updated = [
      ...state.activeSets,
      DraftWorkoutSet(
        exercise: exercise,
        setNumber: nextSetNumber,
        reps: reps,
        weightKg: weightKg,
      ),
    ];

    state = state.copyWith(activeSets: updated);
  }

  void removeDraftSetAt(int index) {
    final copy = [...state.activeSets]..removeAt(index);
    state = state.copyWith(activeSets: copy);
  }

  Future<String?> saveActiveWorkout({
    required String title,
    required int durationMinutes,
  }) async {
    if (state.activeSets.isEmpty) {
      return 'Add at least one set before finishing your workout.';
    }

    state = state.copyWith(isSaving: true);
    try {
      await ref.read(workoutRepositoryProvider).logWorkoutSession(
            title: title,
            durationMinutes: durationMinutes,
            sets: state.activeSets,
          );
      state = state.copyWith(activeSets: const [], isSaving: false);
      await refreshHistory();
      return null;
    } catch (e) {
      state = state.copyWith(isSaving: false);
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<void> deleteSession(String sessionId) async {
    await ref.read(workoutRepositoryProvider).deleteSession(sessionId);
    await refreshHistory();
  }
}

final workoutProvider = NotifierProvider<WorkoutNotifier, WorkoutState>(
  WorkoutNotifier.new,
);