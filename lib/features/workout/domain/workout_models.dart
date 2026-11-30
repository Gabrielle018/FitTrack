class ExerciseItem {
  final String id;
  final String name;
  final String muscleGroup;
  final String equipment;

  const ExerciseItem({
    required this.id,
    required this.name,
    required this.muscleGroup,
    required this.equipment,
  });

  factory ExerciseItem.fromMap(Map<String, dynamic> map) {
    return ExerciseItem(
      id: map['id'] as String,
      name: map['name'] as String,
      muscleGroup: map['muscle_group'] as String,
      equipment: (map['equipment'] as String?) ?? 'other',
    );
  }
}

class DraftWorkoutSet {
  final ExerciseItem exercise;
  final int setNumber;
  final int reps;
  final double weightKg;

  const DraftWorkoutSet({
    required this.exercise,
    required this.setNumber,
    required this.reps,
    required this.weightKg,
  });

  double get volumeKg => reps * weightKg;
}

class LoggedSetSummary {
  final String exerciseName;
  final String muscleGroup;
  final int setNumber;
  final int reps;
  final double weightKg;

  const LoggedSetSummary({
    required this.exerciseName,
    required this.muscleGroup,
    required this.setNumber,
    required this.reps,
    required this.weightKg,
  });
}

class WorkoutSessionLog {
  final String id;
  final String title;
  final int durationMinutes;
  final DateTime performedAt;
  final List<LoggedSetSummary> sets;

  const WorkoutSessionLog({
    required this.id,
    required this.title,
    required this.durationMinutes,
    required this.performedAt,
    required this.sets,
  });

  double get totalVolumeKg =>
      sets.fold(0.0, (sum, s) => sum + (s.reps * s.weightKg));
}