class FoodLogItem {
  final String id;
  final String mealType;
  final String foodName;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final DateTime loggedDate;

  const FoodLogItem({
    required this.id,
    required this.mealType,
    required this.foodName,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.loggedDate,
  });

  factory FoodLogItem.fromMap(Map<String, dynamic> map) {
    return FoodLogItem(
      id: map['id'] as String,
      mealType: (map['meal_type'] as String?) ?? 'snack',
      foodName: (map['food_name'] as String?) ?? 'Food Item',
      calories: (map['calories'] as num?)?.toDouble() ?? 0,
      proteinG: (map['protein_g'] as num?)?.toDouble() ?? 0,
      carbsG: (map['carbs_g'] as num?)?.toDouble() ?? 0,
      fatG: (map['fat_g'] as num?)?.toDouble() ?? 0,
      loggedDate: DateTime.tryParse(map['logged_date']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class WaterLogItem {
  final String id;
  final int amountMl;
  final DateTime createdAt;

  const WaterLogItem({
    required this.id,
    required this.amountMl,
    required this.createdAt,
  });

  factory WaterLogItem.fromMap(Map<String, dynamic> map) {
    return WaterLogItem(
      id: map['id'] as String,
      amountMl: (map['amount_ml'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class QuickFoodPreset {
  final String name;
  final String category;
  final String defaultMealType;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;

  const QuickFoodPreset({
    required this.name,
    required this.category,
    required this.defaultMealType,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  static const List<QuickFoodPreset> defaults = [
    // 1. PROTEIN STAPLES
    QuickFoodPreset(
      name: '1 Whole Boiled Egg',
      category: 'Protein',
      defaultMealType: 'breakfast',
      calories: 72,
      proteinG: 6.3,
      carbsG: 0.4,
      fatG: 4.8,
    ),
    QuickFoodPreset(
      name: '2 Whole Boiled Eggs',
      category: 'Protein',
      defaultMealType: 'breakfast',
      calories: 144,
      proteinG: 12.6,
      carbsG: 1.1,
      fatG: 9.5,
    ),
    QuickFoodPreset(
      name: '3 Egg Whites Only',
      category: 'Protein',
      defaultMealType: 'breakfast',
      calories: 51,
      proteinG: 10.8,
      carbsG: 0.7,
      fatG: 0.2,
    ),
    QuickFoodPreset(
      name: 'Chicken Breast (150g cooked)',
      category: 'Protein',
      defaultMealType: 'lunch',
      calories: 248,
      proteinG: 46.5,
      carbsG: 0,
      fatG: 5.4,
    ),
    QuickFoodPreset(
      name: 'Chicken Thigh / Drumstick w/ Skin (150g)',
      category: 'Protein',
      defaultMealType: 'lunch',
      calories: 330,
      proteinG: 35.0,
      carbsG: 0,
      fatG: 20.0,
    ),
    QuickFoodPreset(
      name: 'Tilapia Fillet (150g grilled/steamed)',
      category: 'Protein',
      defaultMealType: 'lunch',
      calories: 192,
      proteinG: 39.0,
      carbsG: 0,
      fatG: 4.0,
    ),
    QuickFoodPreset(
      name: 'Bangus / Milkfish (150g ihaw/paksiw)',
      category: 'Protein',
      defaultMealType: 'dinner',
      calories: 220,
      proteinG: 34.0,
      carbsG: 0,
      fatG: 9.0,
    ),
    QuickFoodPreset(
      name: 'Canned Tuna in Water (120g drained)',
      category: 'Protein',
      defaultMealType: 'lunch',
      calories: 110,
      proteinG: 25.0,
      carbsG: 0,
      fatG: 1.0,
    ),
    QuickFoodPreset(
      name: 'Canned Tuna in Oil (120g drained)',
      category: 'Protein',
      defaultMealType: 'lunch',
      calories: 210,
      proteinG: 23.0,
      carbsG: 0,
      fatG: 12.0,
    ),
    QuickFoodPreset(
      name: 'Tokwa / Firm Tofu (150g)',
      category: 'Protein',
      defaultMealType: 'dinner',
      calories: 130,
      proteinG: 14.0,
      carbsG: 3.0,
      fatG: 7.0,
    ),
    QuickFoodPreset(
      name: 'Monggo / Mung Beans (1 cup cooked)',
      category: 'Protein',
      defaultMealType: 'lunch',
      calories: 212,
      proteinG: 14.0,
      carbsG: 39.0,
      fatG: 0.8,
    ),
    QuickFoodPreset(
      name: 'Lean Ground Beef / Pork Kasim (150g)',
      category: 'Protein',
      defaultMealType: 'dinner',
      calories: 330,
      proteinG: 38.0,
      carbsG: 0,
      fatG: 19.0,
    ),

    // 2. CARBS & RICE STAPLES
    QuickFoodPreset(
      name: 'Steamed White Rice (1 cup, 150g)',
      category: 'Carbs',
      defaultMealType: 'lunch',
      calories: 205,
      proteinG: 4.3,
      carbsG: 44.5,
      fatG: 0.4,
    ),
    QuickFoodPreset(
      name: 'Half Cup White Rice (75g)',
      category: 'Carbs',
      defaultMealType: 'lunch',
      calories: 103,
      proteinG: 2.1,
      carbsG: 22.3,
      fatG: 0.2,
    ),
    QuickFoodPreset(
      name: 'Garlic Fried Rice / Sinangag (1 cup)',
      category: 'Carbs',
      defaultMealType: 'breakfast',
      calories: 260,
      proteinG: 5.0,
      carbsG: 46.0,
      fatG: 6.0,
    ),
    QuickFoodPreset(
      name: 'Brown Rice (1 cup cooked)',
      category: 'Carbs',
      defaultMealType: 'lunch',
      calories: 216,
      proteinG: 5.0,
      carbsG: 45.0,
      fatG: 1.8,
    ),
    QuickFoodPreset(
      name: 'Kamote / Sweet Potato (150g boiled)',
      category: 'Carbs',
      defaultMealType: 'snack',
      calories: 135,
      proteinG: 2.5,
      carbsG: 31.0,
      fatG: 0.1,
    ),
    QuickFoodPreset(
      name: 'Saba Banana (1 medium)',
      category: 'Carbs',
      defaultMealType: 'snack',
      calories: 122,
      proteinG: 0.8,
      carbsG: 32.0,
      fatG: 0.3,
    ),
    QuickFoodPreset(
      name: 'Lakatan Banana (1 medium)',
      category: 'Carbs',
      defaultMealType: 'snack',
      calories: 105,
      proteinG: 1.3,
      carbsG: 27.0,
      fatG: 0.4,
    ),
    QuickFoodPreset(
      name: 'Rolled Oats (50g dry)',
      category: 'Carbs',
      defaultMealType: 'breakfast',
      calories: 190,
      proteinG: 6.5,
      carbsG: 34.0,
      fatG: 3.5,
    ),
    QuickFoodPreset(
      name: 'Tasty / Wheat Bread (2 slices)',
      category: 'Carbs',
      defaultMealType: 'breakfast',
      calories: 140,
      proteinG: 5.0,
      carbsG: 26.0,
      fatG: 1.5,
    ),

    // 3. PINOY MEALS (LUTONG-BAHAY & CARINDERIA)
    QuickFoodPreset(
      name: 'Tapsilog (1 serving)',
      category: 'Pinoy Meals',
      defaultMealType: 'breakfast',
      calories: 650,
      proteinG: 28.0,
      carbsG: 62.0,
      fatG: 30.0,
    ),
    QuickFoodPreset(
      name: 'Hotsilog / Tocilog (1 serving)',
      category: 'Pinoy Meals',
      defaultMealType: 'breakfast',
      calories: 660,
      proteinG: 20.0,
      carbsG: 60.0,
      fatG: 35.0,
    ),
    QuickFoodPreset(
      name: 'Bangsilog (1 serving)',
      category: 'Pinoy Meals',
      defaultMealType: 'breakfast',
      calories: 580,
      proteinG: 32.0,
      carbsG: 52.0,
      fatG: 25.0,
    ),
    QuickFoodPreset(
      name: 'Chicken Adobo (1 serving w/ sauce)',
      category: 'Pinoy Meals',
      defaultMealType: 'dinner',
      calories: 340,
      proteinG: 32.0,
      carbsG: 6.0,
      fatG: 20.0,
    ),
    QuickFoodPreset(
      name: 'Sinigang na Baboy (1 bowl)',
      category: 'Pinoy Meals',
      defaultMealType: 'lunch',
      calories: 320,
      proteinG: 22.0,
      carbsG: 10.0,
      fatG: 21.0,
    ),
    QuickFoodPreset(
      name: 'Sinigang na Hipon / Isda (1 bowl)',
      category: 'Pinoy Meals',
      defaultMealType: 'lunch',
      calories: 180,
      proteinG: 24.0,
      carbsG: 8.0,
      fatG: 5.0,
    ),
    QuickFoodPreset(
      name: 'Ginisang Sayote / Sitaw w/ Giniling (1 cup)',
      category: 'Pinoy Meals',
      defaultMealType: 'dinner',
      calories: 190,
      proteinG: 14.0,
      carbsG: 12.0,
      fatG: 9.0,
    ),
    QuickFoodPreset(
      name: 'Tinola / Nilagang Manok (1 bowl)',
      category: 'Pinoy Meals',
      defaultMealType: 'dinner',
      calories: 230,
      proteinG: 28.0,
      carbsG: 8.0,
      fatG: 9.0,
    ),
    QuickFoodPreset(
      name: 'Paksiw na Bangus / Galunggong (1 serving)',
      category: 'Pinoy Meals',
      defaultMealType: 'dinner',
      calories: 215,
      proteinG: 28.0,
      carbsG: 4.0,
      fatG: 9.0,
    ),

    // 4. SNACKS, FRUITS & SUPPLEMENTS
    QuickFoodPreset(
      name: 'Whey Protein (1 scoop)',
      category: 'Snacks',
      defaultMealType: 'snack',
      calories: 120,
      proteinG: 24.0,
      carbsG: 3.0,
      fatG: 1.5,
    ),
    QuickFoodPreset(
      name: 'Greek / Plain Yogurt (1 cup, 170g)',
      category: 'Snacks',
      defaultMealType: 'snack',
      calories: 110,
      proteinG: 15.0,
      carbsG: 7.0,
      fatG: 2.0,
    ),
    QuickFoodPreset(
      name: 'Low-Fat / Skim Milk (250ml)',
      category: 'Snacks',
      defaultMealType: 'snack',
      calories: 105,
      proteinG: 8.5,
      carbsG: 12.0,
      fatG: 2.5,
    ),
    QuickFoodPreset(
      name: 'Peanuts / Mani (30g handful)',
      category: 'Snacks',
      defaultMealType: 'snack',
      calories: 175,
      proteinG: 7.5,
      carbsG: 5.0,
      fatG: 14.5,
    ),
    QuickFoodPreset(
      name: 'Peanut Butter (1 tbsp, 16g)',
      category: 'Snacks',
      defaultMealType: 'snack',
      calories: 95,
      proteinG: 4.0,
      carbsG: 3.0,
      fatG: 8.0,
    ),
    QuickFoodPreset(
      name: 'SkyFlakes / Soda Crackers (4 pcs)',
      category: 'Snacks',
      defaultMealType: 'snack',
      calories: 110,
      proteinG: 2.0,
      carbsG: 18.0,
      fatG: 3.0,
    ),
    QuickFoodPreset(
      name: 'Pineapple / Pakwan / Papaya (1 cup)',
      category: 'Snacks',
      defaultMealType: 'snack',
      calories: 65,
      proteinG: 1.0,
      carbsG: 16.0,
      fatG: 0.2,
    ),
  ];
}