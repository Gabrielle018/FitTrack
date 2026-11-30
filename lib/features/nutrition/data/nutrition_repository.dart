import 'package:supabase_flutter/supabase_flutter.dart';
import '../domain/nutrition_models.dart';

class NutritionRepository {
  final SupabaseClient _client;

  NutritionRepository(this._client);

  String _dateOnly(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<List<FoodLogItem>> fetchFoodLogsForDate(DateTime date) async {
    final user = _client.auth.currentUser;
    if (user == null) return [];

    final rows = await _client
        .from('food_logs')
        .select()
        .eq('user_id', user.id)
        .eq('logged_date', _dateOnly(date))
        .order('created_at', ascending: false);

    return (rows as List)
        .map((e) => FoodLogItem.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<WaterLogItem>> fetchWaterLogsForDate(DateTime date) async {
    final user = _client.auth.currentUser;
    if (user == null) return [];

    final rows = await _client
        .from('water_logs')
        .select()
        .eq('user_id', user.id)
        .eq('logged_date', _dateOnly(date))
        .order('created_at', ascending: false);

    return (rows as List)
        .map((e) => WaterLogItem.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<FoodLogItem> addFoodLog({
    required String mealType,
    required String foodName,
    required double calories,
    required double proteinG,
    required double carbsG,
    required double fatG,
    required DateTime date,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to log food.');
    }

    final cleanName = foodName.trim();
    if (cleanName.isEmpty) {
      throw Exception('Food name cannot be empty.');
    }

    final inserted = await _client
        .from('food_logs')
        .insert({
          'user_id': user.id,
          'meal_type': mealType,
          'food_name': cleanName,
          'calories': calories,
          'protein_g': proteinG,
          'carbs_g': carbsG,
          'fat_g': fatG,
          'logged_date': _dateOnly(date),
        })
        .select()
        .single();

    return FoodLogItem.fromMap(inserted);
  }

  Future<void> deleteFoodLog(String id) async {
    await _client.from('food_logs').delete().eq('id', id);
  }

  Future<WaterLogItem> addWaterLog({
    required int amountMl,
    required DateTime date,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to log water.');
    }

    final inserted = await _client
        .from('water_logs')
        .insert({
          'user_id': user.id,
          'amount_ml': amountMl,
          'logged_date': _dateOnly(date),
        })
        .select()
        .single();

    return WaterLogItem.fromMap(inserted);
  }

  Future<void> deleteWaterLog(String id) async {
    await _client.from('water_logs').delete().eq('id', id);
  }
}