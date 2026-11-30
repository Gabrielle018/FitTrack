import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/nutrition_repository.dart';
import '../domain/nutrition_models.dart';

class NutritionState {
  final DateTime selectedDate;
  final List<FoodLogItem> foodLogs;
  final List<WaterLogItem> waterLogs;
  final bool isLoading;
  final bool isSaving;

  const NutritionState({
    required this.selectedDate,
    this.foodLogs = const [],
    this.waterLogs = const [],
    this.isLoading = false,
    this.isSaving = false,
  });

  double get totalCalories =>
      foodLogs.fold(0, (sum, item) => sum + item.calories);
  double get totalProteinG =>
      foodLogs.fold(0, (sum, item) => sum + item.proteinG);
  double get totalCarbsG =>
      foodLogs.fold(0, (sum, item) => sum + item.carbsG);
  double get totalFatG =>
      foodLogs.fold(0, (sum, item) => sum + item.fatG);
  int get totalWaterMl =>
      waterLogs.fold(0, (sum, item) => sum + item.amountMl);

  NutritionState copyWith({
    DateTime? selectedDate,
    List<FoodLogItem>? foodLogs,
    List<WaterLogItem>? waterLogs,
    bool? isLoading,
    bool? isSaving,
  }) {
    return NutritionState(
      selectedDate: selectedDate ?? this.selectedDate,
      foodLogs: foodLogs ?? this.foodLogs,
      waterLogs: waterLogs ?? this.waterLogs,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
    );
  }
}

final nutritionRepositoryProvider = Provider<NutritionRepository>((ref) {
  return NutritionRepository(Supabase.instance.client);
});

class NutritionNotifier extends Notifier<NutritionState> {
  @override
  NutritionState build() {
    final today = DateTime.now();
    Future.microtask(() => loadForDate(today));
    return NutritionState(selectedDate: today, isLoading: true);
  }

  Future<void> loadForDate(DateTime date) async {
    state = state.copyWith(selectedDate: date, isLoading: true);
    try {
      final repo = ref.read(nutritionRepositoryProvider);
      final results = await Future.wait([
        repo.fetchFoodLogsForDate(date),
        repo.fetchWaterLogsForDate(date),
      ]);
      state = state.copyWith(
        foodLogs: results[0] as List<FoodLogItem>,
        waterLogs: results[1] as List<WaterLogItem>,
        isLoading: false,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<String?> logFood({
    required String mealType,
    required String foodName,
    required double calories,
    required double proteinG,
    required double carbsG,
    required double fatG,
  }) async {
    state = state.copyWith(isSaving: true);
    try {
      final item = await ref.read(nutritionRepositoryProvider).addFoodLog(
            mealType: mealType,
            foodName: foodName,
            calories: calories,
            proteinG: proteinG,
            carbsG: carbsG,
            fatG: fatG,
            date: state.selectedDate,
          );
      state = state.copyWith(
        foodLogs: [item, ...state.foodLogs],
        isSaving: false,
      );
      return null;
    } catch (e) {
      state = state.copyWith(isSaving: false);
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<void> removeFoodLog(String id) async {
    final previous = state.foodLogs;
    state = state.copyWith(
      foodLogs: previous.where((e) => e.id != id).toList(),
    );
    try {
      await ref.read(nutritionRepositoryProvider).deleteFoodLog(id);
    } catch (_) {
      state = state.copyWith(foodLogs: previous);
    }
  }

  Future<String?> logWater(int amountMl) async {
    try {
      final entry = await ref.read(nutritionRepositoryProvider).addWaterLog(
            amountMl: amountMl,
            date: state.selectedDate,
          );
      state = state.copyWith(waterLogs: [entry, ...state.waterLogs]);
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<void> removeLatestWaterLog() async {
    if (state.waterLogs.isEmpty) return;
    final latest = state.waterLogs.first;
    final previous = state.waterLogs;
    state = state.copyWith(waterLogs: previous.sublist(1));
    try {
      await ref.read(nutritionRepositoryProvider).deleteWaterLog(latest.id);
    } catch (_) {
      state = state.copyWith(waterLogs: previous);
    }
  }
}

final nutritionProvider =
    NotifierProvider<NutritionNotifier, NutritionState>(NutritionNotifier.new);