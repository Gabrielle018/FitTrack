import 'package:supabase_flutter/supabase_flutter.dart';
import '../domain/workout_models.dart';

class WorkoutRepository {
  final SupabaseClient _client;

  WorkoutRepository(this._client);

  Future<List<ExerciseItem>> fetchExercises() async {
    final rows = await _client
        .from('exercises')
        .select('id, name, muscle_group, equipment')
        .order('muscle_group')
        .order('name');

    return (rows as List<dynamic>)
        .map((r) => ExerciseItem.fromMap(r as Map<String, dynamic>))
        .toList();
  }

  Future<List<WorkoutSessionLog>> fetchRecentSessions() async {
    final user = _client.auth.currentUser;
    if (user == null) return [];

    final rows = await _client
        .from('workout_sessions')
        .select('''
          id,
          title,
          duration_minutes,
          performed_at,
          workout_sets (
            set_number,
            reps,
            weight_kg,
            exercises ( name, muscle_group )
          )
        ''')
        .eq('user_id', user.id)
        .order('performed_at', ascending: false)
        .limit(15);

    return (rows as List<dynamic>).map((raw) {
      final map = raw as Map<String, dynamic>;
      final rawSets = (map['workout_sets'] as List<dynamic>?) ?? [];
      final parsedSets = rawSets.map((s) {
        final setMap = s as Map<String, dynamic>;
        final exMap = (setMap['exercises'] as Map<String, dynamic>?) ?? {};
        return LoggedSetSummary(
          exerciseName: (exMap['name'] as String?) ?? 'Exercise',
          muscleGroup: (exMap['muscle_group'] as String?) ?? 'other',
          setNumber: (setMap['set_number'] as num?)?.toInt() ?? 1,
          reps: (setMap['reps'] as num?)?.toInt() ?? 0,
          weightKg: (setMap['weight_kg'] as num?)?.toDouble() ?? 0.0,
        );
      }).toList()
        ..sort((a, b) => a.setNumber.compareTo(b.setNumber));

      return WorkoutSessionLog(
        id: map['id'] as String,
        title: (map['title'] as String?) ?? 'Workout Session',
        durationMinutes: (map['duration_minutes'] as num?)?.toInt() ?? 45,
        performedAt: DateTime.parse(map['performed_at'] as String).toLocal(),
        sets: parsedSets,
      );
    }).toList();
  }

  Future<void> logWorkoutSession({
    required String title,
    required int durationMinutes,
    required List<DraftWorkoutSet> sets,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to log a workout.');
    }
    if (sets.isEmpty) {
      throw Exception('Add at least one set before saving the workout.');
    }

    final insertedSession = await _client
        .from('workout_sessions')
        .insert({
          'user_id': user.id,
          'title': title.trim().isEmpty ? 'Strength Session' : title.trim(),
          'duration_minutes': durationMinutes,
          'performed_at': DateTime.now().toUtc().toIso8601String(),
        })
        .select('id')
        .single();

    final sessionId = insertedSession['id'] as String;

    final setPayloads = sets.map((s) {
      return {
        'session_id': sessionId,
        'exercise_id': s.exercise.id,
        'set_number': s.setNumber,
        'reps': s.reps,
        'weight_kg': s.weightKg,
      };
    }).toList();

    await _client.from('workout_sets').insert(setPayloads);
  }

  Future<ExerciseItem> createCustomExercise({
    required String name,
    required String muscleGroup,
    required String equipment,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to add a custom exercise.');
    }

    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw Exception('Exercise name cannot be empty.');
    }

    final inserted = await _client
        .from('exercises')
        .insert({
          'name': cleanName,
          'muscle_group': muscleGroup,
          'equipment': equipment,
          'is_custom': true,
          'created_by': user.id,
        })
        .select('id, name, muscle_group, equipment')
        .single();

    return ExerciseItem.fromMap(inserted);
  }

  Future<void> deleteSession(String sessionId) async {
    await _client.from('workout_sessions').delete().eq('id', sessionId);
  }
}