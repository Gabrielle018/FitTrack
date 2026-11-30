import 'package:supabase_flutter/supabase_flutter.dart';

class AiCoachResponse {
  final String headline;
  final String summary;
  final List<String> actionItems;
  final String macroFocus;

  const AiCoachResponse({
    required this.headline,
    required this.summary,
    required this.actionItems,
    required this.macroFocus,
  });

  factory AiCoachResponse.fromJson(Map<String, dynamic> json) {
    return AiCoachResponse(
      headline: (json['headline'] ?? 'Coach Recommendation').toString(),
      summary: (json['summary'] ?? '').toString(),
      actionItems: (json['actionItems'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      macroFocus: (json['macroFocus'] ?? '').toString(),
    );
  }
}

class AiCoachService {
  final SupabaseClient _client;

  AiCoachService([SupabaseClient? client])
      : _client = client ?? Supabase.instance.client;

  Future<AiCoachResponse> askCoach({
    required String question,
    String goal = 'Body Recomposition',
    double calories = 0,
    double proteinG = 0,
    double carbsG = 0,
    double fatG = 0,
    int waterMl = 0,
    List<String> recentFoods = const [],
  }) async {
    try {
      final res = await _client.functions.invoke(
        'ai-fitness-coach',
        body: {
          'question': question,
          'goal': goal,
          'calories': calories,
          'proteinG': proteinG,
          'carbsG': carbsG,
          'fatG': fatG,
          'waterMl': waterMl,
          'recentFoods': recentFoods,
        },
      );

      final data = res.data;
      if (data is Map<String, dynamic>) {
        if (data['error'] != null) {
          return _buildSmartFallback(
            question: question,
            goal: goal,
            calories: calories,
            proteinG: proteinG,
            carbsG: carbsG,
            fatG: fatG,
            waterMl: waterMl,
          );
        }
        return AiCoachResponse.fromJson(data);
      }
    } catch (_) {
      return _buildSmartFallback(
        question: question,
        goal: goal,
        calories: calories,
        proteinG: proteinG,
        carbsG: carbsG,
        fatG: fatG,
        waterMl: waterMl,
      );
    }

    return _buildSmartFallback(
      question: question,
      goal: goal,
      calories: calories,
      proteinG: proteinG,
      carbsG: carbsG,
      fatG: fatG,
      waterMl: waterMl,
    );
  }

  AiCoachResponse _buildSmartFallback({
    required String question,
    required String goal,
    required double calories,
    required double proteinG,
    required double carbsG,
    required double fatG,
    required int waterMl,
  }) {
    final q = question.toLowerCase();

    if (q.contains('upper') || q.contains('lower') || q.contains('lift') || q.contains('workout')) {
      return AiCoachResponse(
        headline: 'Upper/Lower Progressive Overload Plan ($goal)',
        summary:
            'Keep compound lifts heavy with strict form, and only add weight once you hit the top of your target rep range cleanly across all working sets.',
        macroFocus:
            'Today: ${calories.toStringAsFixed(0)} kcal • ${proteinG.toStringAsFixed(0)}g Protein logged',
        actionItems: const [
          'Use double progression: hit all target reps (e.g., 3x6–8) with 1–2 reps in reserve before adding 2.5–5 lbs next session.',
          'Prioritize primary compound lifts first (incline press, rows, squats, RDLs/deadlifts) before isolation accessories.',
          'Aim for 1.6–2.2g protein per kg bodyweight and 7–8 hours of sleep to support recovery.',
        ],
      );
    }

    if (q.contains('pinoy') || q.contains('meal') || q.contains('budget') || q.contains('food')) {
      return AiCoachResponse(
        headline: 'High-Protein Budget Pinoy Meal Idea',
        summary:
            'A lean, budget-friendly plate built around whole Filipino staples keeps protein high without blowing your daily calorie target.',
        macroFocus: 'Target: ~450 kcal | 42g Protein | 45g Carbs | 9g Fat',
        actionItems: const [
          '150g grilled or air-fried chicken breast (or 1 can tuna in water + 2 boiled eggs) for ~38–42g protein.',
          'Pair with 1 cup steamed white rice (~200 kcal) and blanched kangkong, okra, or steamed talong.',
          'Skip heavy sugary sauces and stick to calamansi, soy sauce, and chili to save 100+ hidden oil calories.',
        ],
      );
    }

    if (q.contains('recovery') || q.contains('hydration') || q.contains('water')) {
      final remainingWater = (2500 - waterMl).clamp(0, 2500);
      return AiCoachResponse(
        headline: 'Post-Workout Recovery & Hydration Check',
      summary:
    'You have logged $waterMl ml of water and ${proteinG.toStringAsFixed(1)}g protein so far today.',
        macroFocus: remainingWater > 0
            ? 'Drink ~$remainingWater ml more water today'
            : 'Daily hydration target (2,500 ml) hit!',
        actionItems: [
          remainingWater > 0
              ? 'Spread $remainingWater ml of water across the rest of your day, especially 500 ml within 1 hour post-training.'
              : 'Maintain steady water intake and add a pinch of salt or electrolytes if you sweated heavily.',
          'Include 30–40g lean protein and easily digestible carbs (rice, banana, or oats) in your post-workout meal.',
          'Log your post-workout meal immediately in FitTrack so your remaining evening macro budget stays accurate.',
        ],
      );
    }

    final proteinGap = (140 - proteinG).clamp(0, 140);
    return AiCoachResponse(
      headline: 'Daily Macro Check-In ($goal)',
     summary:
    'So far today you have logged ${calories.toStringAsFixed(0)} kcal (${proteinG.toStringAsFixed(1)}g P / ${carbsG.toStringAsFixed(1)}g C / ${fatG.toStringAsFixed(1)}g F) and $waterMl ml water.',
      macroFocus: proteinGap > 0
          ? 'Aim for ~${proteinGap.toStringAsFixed(0)}g more protein before bed'
          : 'Great job hitting a strong daily protein intake!',
      actionItems: [
        proteinGap > 0
            ? 'Anchor your next meal around 150g chicken breast, 3–4 eggs, or 200g tokwa to close your ${proteinGap.toStringAsFixed(0)}g protein gap.'
            : 'Keep remaining meals balanced with fiber-rich veggies and controlled cooking oils.',
        'Keep rice portions consistent with your $goal phase (1 cup per meal for cut/recomp, 1.5–2 cups around heavy lower-body sessions).',
        'Aim for at least 2,500 ml total daily water intake to support strength output and satiety.',
      ],
    );
  }
}