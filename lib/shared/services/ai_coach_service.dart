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

enum _CoachTopic {
  greeting,
  thanks,
  capabilities,
  proteinOnly,
  pinoyMeal,
  prePostWorkoutMeal,
  cheatMealRecovery,
  macroSplitCarbsFat,
  supplements,
  cardioTiming,
  bellyFatSpotReduction,
  beginnerStartSplit,
  setsRepsRest,
  sorenessDoms,
  plateauDeload,
  volumeRpeFailure,
  laggingMuscle,
  cutBulkRecomp,
  sleepRecovery,
  workoutLift,
  recoveryHydration,
  weightGoal,
  motivation,
  macroCheckIn,
  general,
}

class AiCoachService {
  final SupabaseClient _client;

  AiCoachService([SupabaseClient? client])
      : _client = client ?? Supabase.instance.client;

  static const Set<String> _tagalogMarkers = {
    'kumusta',
    'musta',
    'kamusta',
    'salamat',
    'maraming',
    'sige',
    'ano',
    'paano',
    'bakit',
    'saan',
    'ilan',
    'ilang',
    'kailan',
    'ko',
    'mo',
    'ka',
    'ako',
    'ikaw',
    'tayo',
    'natin',
    'nyo',
    'niyo',
    'ngayon',
    'araw',
    'buod',
    'lahat',
    'timbang',
    'kilo',
    'bawas',
    'dagdag',
    'kain',
    'kumain',
    'kakainin',
    'natira',
    'gutom',
    'pagkain',
    'protina',
    'tubig',
    'inom',
    'uminom',
    'litro',
    'uhaw',
    'lakas',
    'bubuhat',
    'buhat',
    'ensayo',
    'tamad',
    'pagod',
    'sipag',
    'pwede',
    'pede',
    'hapunan',
    'almusal',
    'tanghalian',
    'meryenda',
    'baguhan',
    'beses',
    'linggo',
    'masakit',
    'katawan',
    'ngalay',
    'pahinga',
    'kailangan',
    'tiyan',
    'bilbil',
    'paliitin',
    'tumataas',
    'sabay',
    'kanin',
    'bago',
    'pagkatapos',
    'napasobra',
    'tulog',
    'puyat',
    'palakihin',
    'dapat',
    'ba',
    'po',
  };

  static const Set<String> _englishMarkers = {
    'hi',
    'hii',
    'hiii',
    'hello',
    'helloo',
    'hey',
    'heyy',
    'yo',
    'sup',
    'good',
    'morning',
    'afternoon',
    'evening',
    'thanks',
    'thank',
    'thx',
    'ty',
    'help',
    'who',
    'what',
    'how',
    'why',
    'where',
    'when',
    'should',
    'can',
    'do',
    'does',
    'is',
    'are',
    'i',
    'my',
    'me',
    'you',
    'your',
    'today',
    'summary',
    'review',
    'adjust',
    'dinner',
    'lunch',
    'breakfast',
    'snack',
    'weight',
    'goal',
    'target',
    'calorie',
    'calories',
    'kcal',
    'eat',
    'eating',
    'food',
    'deficit',
    'surplus',
    'left',
    'meal',
    'hungry',
    'protein',
    'carbs',
    'carb',
    'fat',
    'fats',
    'macros',
    'macro',
    'water',
    'hydrate',
    'hydration',
    'drink',
    'workout',
    'workouts',
    'lift',
    'lifting',
    'upper',
    'lower',
    'strength',
    'sets',
    'reps',
    'rest',
    'recovery',
    'sore',
    'soreness',
    'motivate',
    'motivation',
    'tired',
    'beginner',
    'start',
    'split',
    'whey',
    'creatine',
    'supplement',
    'cardio',
    'treadmill',
    'belly',
    'abs',
    'plateau',
    'stuck',
    'deload',
    'recomp',
    'cut',
    'bulk',
    'cheat',
    'overate',
    'failure',
    'rpe',
    'rir',
    'volume',
    'lagging',
    'sleep',
  };

  static const Map<_CoachTopic, List<String>> _topicKeywords = {
    _CoachTopic.greeting: [
      'hi',
      'hii',
      'hiii',
      'hello',
      'helloo',
      'hey',
      'heyy',
      'yo',
      'sup',
      'kumusta',
      'musta',
      'kamusta',
      'good morning',
      'good afternoon',
      'good evening',
      'magandang umaga',
      'magandang hapon',
      'magandang gabi',
      'coach',
    ],
    _CoachTopic.thanks: [
      'thanks',
      'thank you',
      'thx',
      'ty',
      'salamat',
      'maraming salamat',
      'noted',
      'got it',
      'sige salamat',
    ],
    _CoachTopic.capabilities: [
      'who are you',
      'what can you do',
      'help',
      'features',
      'how do you work',
      'ano kaya mo',
      'paano ka gumagana',
      'ano pwede itanong',
    ],
    _CoachTopic.proteinOnly: [
      'protein',
      'protina',
      'protien',
      'high protein',
      'protein goal',
      'protein gap',
    ],
    _CoachTopic.supplements: [
      'whey',
      'creatine',
      'supplement',
      'supplements',
      'preworkout',
      'pre workout',
      'bcaa',
      'eaa',
      'mass gainer',
      'fat burner',
      'fish oil',
      'multivitamin',
    ],
    _CoachTopic.cardioTiming: [
      'cardio',
      'treadmill',
      'run',
      'running',
      'jog',
      'jogging',
      'walking',
      'steps',
      'hiit',
      'liss',
      'before or after',
      'cardio muna',
      'buhat muna',
    ],
    _CoachTopic.bellyFatSpotReduction: [
      'belly',
      'belly fat',
      'tiyan',
      'bilbil',
      'abs',
      'six pack',
      'spot reduce',
      'spot reduction',
      'paliitin',
      'love handles',
      'lower belly',
    ],
    _CoachTopic.beginnerStartSplit: [
      'beginner',
      'baguhan',
      'how to start',
      'getting started',
      'days a week',
      'how many days',
      'ilang beses',
      'schedule',
      'split',
      'push pull legs',
      'ppl',
      'full body',
      'bro split',
      'upper lower split',
    ],
    _CoachTopic.setsRepsRest: [
      'sets',
      'reps',
      'rest time',
      'how long rest',
      'pahinga',
      'ilang sets',
      'ilang reps',
      'hypertrophy',
      'rep range',
      'how heavy',
    ],
    _CoachTopic.sorenessDoms: [
      'sore',
      'soreness',
      'doms',
      'masakit katawan',
      'masakit ang katawan',
      'ngalay',
      'stiff',
      'aching',
      'still lift when sore',
    ],
    _CoachTopic.plateauDeload: [
      'plateau',
      'stuck',
      'stall',
      'stalled',
      'hindi tumataas',
      'deload',
      'fatigue',
      'burnout',
      'cns',
      'overtraining',
      'overreaching',
      'joint pain',
      'masakit joints',
    ],
    _CoachTopic.volumeRpeFailure: [
      'failure',
      'to failure',
      'rpe',
      'rir',
      'reps in reserve',
      'intensity',
      'drop set',
      'superset',
      'myo reps',
      'weekly volume',
      'sets per week',
      'junk volume',
      '2x a week',
      'frequency',
    ],
    _CoachTopic.laggingMuscle: [
      'lagging',
      'weak point',
      'upper chest',
      'rear delt',
      'side delt',
      'calves',
      'forearms',
      'arms',
      'biceps',
      'triceps',
      'back width',
      'lats',
      'glutes',
      'palakihin',
      'symmetry',
    ],
    _CoachTopic.cutBulkRecomp: [
      'cut',
      'cutting',
      'bulk',
      'bulking',
      'lean bulk',
      'dirty bulk',
      'recomp',
      'recomposition',
      'sabay',
      'build muscle lose fat',
      'lose fat',
      'gain muscle',
      'refeed',
      'diet break',
    ],
    _CoachTopic.macroSplitCarbsFat: [
      'carbs',
      'carb',
      'fat',
      'fats',
      'kanin',
      'rice',
      'keto',
      'low carb',
      'macro split',
      'sugar',
      'asukal',
      'fiber',
    ],
    _CoachTopic.prePostWorkoutMeal: [
      'pre workout meal',
      'preworkout meal',
      'post workout',
      'postworkout',
      'before workout',
      'after workout',
      'bago mag gym',
      'pagkatapos mag gym',
      'meal timing',
      'anabolic window',
    ],
    _CoachTopic.cheatMealRecovery: [
      'cheat meal',
      'cheat day',
      'overate',
      'napasobra',
      'buffet',
      'samgyup',
      'samgyupsal',
      'fast food',
      'jollibee',
      'mcdo',
      'mang inasal',
      'milk tea',
      'party',
      'fiesta',
    ],
    _CoachTopic.sleepRecovery: [
      'sleep',
      'tulog',
      'puyat',
      'insomnia',
      'lack of sleep',
      'kulang sa tulog',
      'cortisol',
      'stress',
    ],
    _CoachTopic.recoveryHydration: [
      'recovery',
      'recover',
      'hydration',
      'hydrate',
      'water',
      'tubig',
      'drink',
      'drank',
      'inom',
      'uminom',
      'litro',
      'liters',
      'ml',
      'uhaw',
      'electrolytes',
    ],
    _CoachTopic.pinoyMeal: [
      'pinoy',
      'filipino',
      'meal',
      'budget',
      'food',
      'kain',
      'kumain',
      'pagkain',
      'dinner',
      'hapunan',
      'lunch',
      'tanghalian',
      'breakfast',
      'almusal',
      'snack',
      'meryenda',
      'gutom',
      'hungry',
      'chicken',
      'manok',
      'egg',
      'eggs',
      'itlog',
      'tuna',
      'tokwa',
      'tilapia',
      'monggo',
      'bangus',
      'sardines',
    ],
    _CoachTopic.workoutLift: [
      'upper',
      'lower',
      'lift',
      'lifting',
      'workout',
      'workouts',
      'gym',
      'pr',
      'prs',
      '1rm',
      'strength',
      'lakas',
      'routine',
      'overload',
      'progressive overload',
      'bubuhat',
      'buhat',
      'ensayo',
      'bench',
      'squat',
      'deadlift',
      'rdl',
      'row',
      'ohp',
    ],
    _CoachTopic.weightGoal: [
      'weight',
      'timbang',
      'kg',
      'kilo',
      'bodyweight',
      'lose weight',
      'gain weight',
      'bawas timbang',
      'dagdag timbang',
      'goal weight',
      'target weight',
      'taba',
      'payat',
      'fluctuation',
      'scale',
    ],
    _CoachTopic.motivation: [
      'motivate',
      'motivation',
      'unmotivated',
      'lazy',
      'tamad',
      'tired',
      'pagod',
      'give up',
      'pep talk',
      'push me',
      'sipag',
      'streak',
      'consistent',
      'consistency',
    ],
    _CoachTopic.macroCheckIn: [
      'macro',
      'macros',
      'calorie',
      'calories',
      'kcal',
      'cal',
      'deficit',
      'surplus',
      'left',
      'natira',
      'review',
      'adjust',
      'summary',
      'check in',
      'status',
      'today',
      'ngayon',
    ],
  };

  bool _isTagalog(String raw) {
    final normalized = _normalize(raw);
    if (normalized.isEmpty) return false;
    final tokens = normalized.split(' ').toSet();
    int tl = 0;
    int en = 0;

    for (final m in _tagalogMarkers) {
      if (tokens.contains(m)) {
        tl += 2;
      } else if (m.length >= 5 && normalized.contains(m)) {
        tl += 1;
      }
    }
    for (final m in _englishMarkers) {
      if (tokens.contains(m)) {
        en += 2;
      } else if (m.length >= 5 && normalized.contains(m)) {
        en += 1;
      }
    }

    if (tl > en) return true;
    if (en > tl) return false;
    return normalized.contains(' po') ||
        normalized.startsWith('kum') ||
        normalized.startsWith('magand');
  }

  _CoachTopic _detectTopic(String raw) {
    final normalized = _normalize(raw);
    if (normalized.isEmpty) return _CoachTopic.general;

    if (RegExp(r'^(hi+|hey+|helo+|yo+|sup|kumusta|musta|kamusta)$')
        .hasMatch(normalized)) {
      return _CoachTopic.greeting;
    }

    final tokens = normalized.split(' ').toSet();
    final scores = <_CoachTopic, int>{};

    for (final entry in _topicKeywords.entries) {
      int score = 0;
      for (final kw in entry.value) {
        if (kw.contains(' ')) {
          if (normalized.contains(kw)) score += 4;
        } else {
          if (tokens.contains(kw)) {
            score += 3;
          } else if (kw.length >= 4 && normalized.contains(kw)) {
            score += 1;
          }
        }
      }
      if (score > 0) scores[entry.key] = score;
    }

    if (scores.isEmpty) return _CoachTopic.general;

    const priorityOrder = [
      _CoachTopic.greeting,
      _CoachTopic.thanks,
      _CoachTopic.capabilities,
      _CoachTopic.supplements,
      _CoachTopic.cardioTiming,
      _CoachTopic.bellyFatSpotReduction,
      _CoachTopic.beginnerStartSplit,
      _CoachTopic.setsRepsRest,
      _CoachTopic.sorenessDoms,
      _CoachTopic.plateauDeload,
      _CoachTopic.volumeRpeFailure,
      _CoachTopic.laggingMuscle,
      _CoachTopic.cutBulkRecomp,
      _CoachTopic.prePostWorkoutMeal,
      _CoachTopic.cheatMealRecovery,
      _CoachTopic.macroSplitCarbsFat,
      _CoachTopic.sleepRecovery,
      _CoachTopic.proteinOnly,
      _CoachTopic.pinoyMeal,
      _CoachTopic.recoveryHydration,
      _CoachTopic.workoutLift,
      _CoachTopic.weightGoal,
      _CoachTopic.motivation,
      _CoachTopic.macroCheckIn,
      _CoachTopic.general,
    ];

    _CoachTopic best = _CoachTopic.general;
    int bestScore = 0;

    for (final topic in priorityOrder) {
      final s = scores[topic] ?? 0;
      if (s > bestScore) {
        bestScore = s;
        best = topic;
      }
    }
    return best;
  }

  String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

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
      final user = _client.auth.currentUser;
      if (user == null) {
        return _buildKeywordResponse(
          question: question,
          goal: goal,
          calories: calories,
          proteinG: proteinG,
          carbsG: carbsG,
          fatG: fatG,
          waterMl: waterMl,
          recentFoods: recentFoods,
        );
      }
    } catch (_) {}

    return _buildKeywordResponse(
      question: question,
      goal: goal,
      calories: calories,
      proteinG: proteinG,
      carbsG: carbsG,
      fatG: fatG,
      waterMl: waterMl,
      recentFoods: recentFoods,
    );
  }

  AiCoachResponse _buildKeywordResponse({
    required String question,
    required String goal,
    required double calories,
    required double proteinG,
    required double carbsG,
    required double fatG,
    required int waterMl,
    required List<String> recentFoods,
  }) {
    final isTl = _isTagalog(question);
    final topic = _detectTopic(question);

    const targetProteinG = 140.0;
    final proteinGap =
        (targetProteinG - proteinG).clamp(0, targetProteinG).toDouble();
    final remainingWater = (2500 - waterMl).clamp(0, 2500);
    final foodsText = recentFoods.isNotEmpty
        ? recentFoods.take(3).join(', ')
        : (isTl ? 'wala pang naka-log na meals' : 'no meals logged yet');

    if (!isTl) {
      switch (topic) {
        case _CoachTopic.greeting:
          return AiCoachResponse(
            headline: 'Hey! Ready to Coach ($goal)',
            summary:
                'Today you have logged ${calories.toStringAsFixed(0)} kcal, ${proteinG.toStringAsFixed(1)}g protein, and $waterMl ml water ($foodsText).',
            macroFocus:
                '${calories.toStringAsFixed(0)} kcal • ${proteinG.toStringAsFixed(0)}g P • ${carbsG.toStringAsFixed(0)}g C • ${fatG.toStringAsFixed(0)}g F',
            actionItems: const [
              'Ask anything from beginner splits, sets/reps, creatine/whey, cardio, and belly fat to plateaus, deloads, RPE/volume, or Pinoy meals.',
              'Type in English or Tagalog and I will match your question with your live FitTrack stats.',
            ],
          );

        case _CoachTopic.thanks:
          return AiCoachResponse(
            headline: 'You\'re Welcome!',
            summary:
                'Stay consistent with your $goal plan—your daily logs keep your recommendations accurate.',
            macroFocus:
                'Logged today: ${calories.toStringAsFixed(0)} kcal • ${proteinG.toStringAsFixed(0)}g Protein',
            actionItems: const [
              'Keep logging meals, water, and lifting sets so your numbers stay up to date.',
            ],
          );

        case _CoachTopic.capabilities:
          return AiCoachResponse(
            headline: 'Beginner to Advanced Coach Topics',
            summary:
                'I cover nutrition, training programming, recovery, and your daily logged macros in both English and Tagalog.',
            macroFocus: 'Goal: $goal • Live Macro & Hydration Aware',
            actionItems: const [
              'Beginner: "how to start", "splits", "sets and reps", "soreness", "whey or creatine", "cardio", "belly fat"',
              'Intermediate: "recomp", "cut or bulk", "carbs and fats", "pre/post workout meal", "overate / cheat meal", "plateau"',
              'Advanced: "deload", "RPE / failure", "weekly volume", "lagging muscle", "sleep / recovery"',
            ],
          );

        case _CoachTopic.proteinOnly:
          return AiCoachResponse(
            headline: 'Protein Intake Breakdown',
            summary: proteinGap > 0
                ? 'You have logged ${proteinG.toStringAsFixed(1)}g of protein today against a ~${targetProteinG.toStringAsFixed(0)}g benchmark (${proteinGap.toStringAsFixed(0)}g remaining).'
                : 'Great job! You have logged ${proteinG.toStringAsFixed(1)}g of protein today and met your ~${targetProteinG.toStringAsFixed(0)}g benchmark.',
            macroFocus: proteinGap > 0
                ? '${proteinG.toStringAsFixed(0)}g / ${targetProteinG.toStringAsFixed(0)}g P • ~${proteinGap.toStringAsFixed(0)}g left'
                : '${proteinG.toStringAsFixed(0)}g / ${targetProteinG.toStringAsFixed(0)}g P • Target hit',
            actionItems: [
              proteinGap > 0
                  ? 'Add ~150g chicken breast (~40g P), 1 can tuna in water (~25–30g P), or 3–4 eggs (~18–24g P) to close the ${proteinGap.toStringAsFixed(0)}g gap.'
                  : 'Distribute your remaining meals evenly and pair lean protein with fiber-rich vegetables.',
              'Current total intake today: ${calories.toStringAsFixed(0)} kcal (${carbsG.toStringAsFixed(0)}g C • ${fatG.toStringAsFixed(0)}g F).',
            ],
          );

        case _CoachTopic.supplements:
          return AiCoachResponse(
            headline: 'Supplements Guide: Whey, Creatine & Pre-Workout',
            summary:
                'Supplements only add the final 5–10% once your daily calories, protein (${proteinG.toStringAsFixed(0)}g logged today), and training consistency are locked in.',
            macroFocus: 'Priority: Whole Food > Creatine Monohydrate > Whey Protein',
            actionItems: const [
              'Creatine Monohydrate: Take 3–5g daily (any time, with water or a meal)—no loading phase needed; expect slight intracellular water weight gain.',
              'Whey Protein: Simply a convenient powdered food (~20–25g protein/scoop) when you cannot hit your protein target through chicken, fish, eggs, or tofu.',
              'Pre-Workout: Optional caffeine (100–200 mg) 30 mins pre-lift; avoid taking it within 6–8 hours of bedtime so sleep recovery stays intact.',
            ],
          );

        case _CoachTopic.cardioTiming:
          return AiCoachResponse(
            headline: 'Cardio vs. Weight Training Strategy',
            summary:
                'Lift weights first while your nervous system and glycogen are fresh, then place cardio afterward or on separate rest days.',
            macroFocus: 'Order: Compound Lifts First → 10–25 min Cardio After',
            actionItems: [
              'Strength priority: Doing hard cardio right before heavy squats, presses, or deadlifts reduces force output and rep quality.',
              'Best options for $goal: 10–20 mins incline treadmill walk post-workout or 7,000–10,000 daily steps to burn calories without hurting leg recovery.',
              'Keep hydration steady ($waterMl ml logged today) when adding extra cardio sessions.',
            ],
          );

        case _CoachTopic.bellyFatSpotReduction:
          return AiCoachResponse(
            headline: 'Belly Fat & Core Training Reality Check',
            summary:
                'You cannot spot-reduce belly fat with crunches alone—fat comes off systemically through a sustained calorie deficit paired with resistance training.',
            macroFocus:
                'Logged today: ${calories.toStringAsFixed(0)} kcal • ${proteinG.toStringAsFixed(0)}g Protein',
            actionItems: const [
              'Maintain a moderate daily calorie deficit (300–500 kcal below TDEE) so fat drops steadily without crashing energy.',
              'Keep protein high (~1.6–2.2g/kg) and lift heavy so you lose fat rather than muscle mass.',
              'Train abs 2–3x/week with progressive resistance (cable crunches, hanging leg raises, planks) so core musculature shows once body fat drops.',
            ],
          );

        case _CoachTopic.beginnerStartSplit:
          return AiCoachResponse(
            headline: 'Beginner Training Split & Weekly Schedule',
            summary:
                'Start with 3 to 4 lifting days per week so you practice key movement patterns frequently while getting plenty of recovery days.',
            macroFocus: 'Recommended: 3x Full Body or 4x Upper/Lower Split',
            actionItems: const [
              '3 Days/Week (Mon/Wed/Fri): Full Body sessions focusing on squats/leg press, bench/push-ups, rows, overhead press, and hinge movements.',
              '4 Days/Week (Mon/Tue/Thu/Fri): Upper / Lower split—gives every muscle group 2x weekly frequency and built-in rest days.',
              'Focus on clean, controlled form for your first 4–8 weeks before pushing max weights.',
            ],
          );

        case _CoachTopic.setsRepsRest:
          return AiCoachResponse(
            headline: 'Optimal Sets, Reps & Rest Intervals',
            summary:
                'Match your rep ranges and rest periods to the exercise type so you maximize mechanical tension without sloppy fatigue.',
            macroFocus:
                'Compounds: 3–4×6–10 (2–3m rest) • Isolations: 2–3×10–15 (90s rest)',
            actionItems: const [
              'Heavy Compounds (bench, squat, deadlift, rows): 3–4 working sets of 5–10 reps with 2–3 minutes rest between sets.',
              'Isolation / Machine Work (curls, lateral raises, leg extensions): 2–3 sets of 10–15 reps with 60–90 seconds rest.',
              'Pick a weight where the last 2 reps slow down noticeably while keeping strict technique.',
            ],
          );

        case _CoachTopic.sorenessDoms:
          return AiCoachResponse(
            headline: 'Muscle Soreness (DOMS) & Training Guidance',
            summary:
                'Post-workout soreness (DOMS) is common after new exercises or higher volume, but soreness is not required for muscle growth.',
            macroFocus:
                'Recovery check: ${proteinG.toStringAsFixed(0)}g Protein • $waterMl ml Water today',
            actionItems: const [
              'Mild-to-moderate soreness: Safe to train—do a thorough 5–10 minute warm-up and train a non-sore muscle group if needed.',
              'Severe pain or restricted range of motion: Take an active recovery day (light walking, mobility) and avoid training the exact same sore muscle.',
              'Speed up recovery with adequate protein, hydration, and 7–8 hours of sleep.',
            ],
          );

        case _CoachTopic.plateauDeload:
          return AiCoachResponse(
            headline: 'Breaking Lifting Plateaus & When to Deload',
            summary:
                'When lifts stall for 2+ weeks or joints feel beat up, accumulated fatigue—not lack of effort—is usually masking your strength.',
            macroFocus:
                'Deload Protocol: Cut Sets by 40–50% & Load by 10–15% for 1 Week',
            actionItems: const [
              'Signs you need a deload: Warm-ups feel unusually heavy, strength regresses across multiple lifts, or sleep/motivation dips.',
              'Break single-lift plateaus: Switch rep targets (e.g., 3×5 to 3×8), add a 2–3 minute rest between heavy sets, or audit your calorie/protein intake.',
              'After a 5–7 day deload, return to normal weights refreshed and resume double progression.',
            ],
          );

        case _CoachTopic.volumeRpeFailure:
          return AiCoachResponse(
            headline: 'Weekly Volume, RPE/RIR & Training to Failure',
            summary:
                'Most lifters grow best on 10–20 hard sets per muscle group per week, keeping 1–2 reps in reserve (RIR) on big compounds.',
            macroFocus:
                'Compounds: 1–2 RIR (RPE 8–9) • Isolations: 0–1 RIR (RPE 9–10)',
            actionItems: const [
              'Stop compound lifts (squats, deadlifts, heavy presses) 1–2 reps shy of failure to protect form and limit central nervous system fatigue.',
              'Save true muscular failure or drop sets for the final set of safe isolation movements (lateral raises, curls, cable pushdowns).',
              'Split your 10–20 weekly sets across 2 sessions per muscle group rather than cramming everything into one marathon session.',
            ],
          );

        case _CoachTopic.laggingMuscle:
          return AiCoachResponse(
            headline: 'Weak-Point / Lagging Muscle Specialization',
            summary:
                'To bring up a stubborn body part (upper chest, side/rear delts, back, arms, or calves), prioritize it early when energy is highest.',
            macroFocus: 'Rule: Train Weak Point First + Add 2–4 Weekly Sets',
            actionItems: const [
              'Exercise order: Place your lagging muscle at the very start of your session while fresh (e.g., incline press before flat bench, or lateral raises early).',
              'Volume allocation: Add 2–4 extra quality sets per week to the weak point while holding other muscles at maintenance volume (6–10 sets/week).',
              'Control the eccentric (lowering phase for 2–3 seconds) and pause briefly in the stretched position.',
            ],
          );

        case _CoachTopic.cutBulkRecomp:
          return AiCoachResponse(
            headline: 'Cut vs. Lean Bulk vs. Body Recomposition',
            summary:
                'Your calorie balance determines the direction of bodyweight, while progressive resistance training and protein decide whether weight changes come from fat or muscle.',
            macroFocus:
                'Current Phase: $goal (${calories.toStringAsFixed(0)} kcal logged today)',
            actionItems: const [
              'Cut (-300 to -500 kcal/day): Best when you want visible fat loss; keep protein high (~2.0g/kg) and maintain lifting weights.',
              'Lean Bulk (+200 to +300 kcal/day): Best when already fairly lean and aiming to maximize muscle/strength gains with minimal fat gain.',
              'Body Recomp (~Maintenance or -200 kcal): Works best for beginners, returning lifters, or higher-body-fat lifters.',
            ],
          );

        case _CoachTopic.macroSplitCarbsFat:
          return AiCoachResponse(
            headline: 'How to Balance Carbs & Dietary Fats',
            summary:
                'Today you have logged ${carbsG.toStringAsFixed(1)}g carbs and ${fatG.toStringAsFixed(1)}g fat alongside ${proteinG.toStringAsFixed(1)}g protein.',
            macroFocus:
                'Today: ${proteinG.toStringAsFixed(0)}g P • ${carbsG.toStringAsFixed(0)}g C • ${fatG.toStringAsFixed(0)}g F',
            actionItems: const [
              'Step 1 (Protein): Lock in ~1.6–2.2g/kg bodyweight first for muscle repair and satiety.',
              'Step 2 (Healthy Fats): Keep fats around 0.7–1.0g/kg (eggs, olive oil, nuts, fatty fish) to support hormone production—avoid dropping fats too low.',
              'Step 3 (Carbs): Fill remaining calories with carbs (rice, oats, potatoes, fruit) to fuel heavy training sessions.',
            ],
          );

        case _CoachTopic.prePostWorkoutMeal:
          return AiCoachResponse(
            headline: 'Pre-Workout & Post-Workout Meal Timing',
            summary:
                'Total daily calories and protein matter most, but smart pre- and post-training meals noticeably improve gym performance and recovery.',
            macroFocus:
                'Pre: Carbs + Lean Protein • Post: 30–40g Protein + Carbs + Water',
            actionItems: const [
              '1–2 hours before lifting: Eat easily digested carbs + moderate protein (e.g., oats with whey/eggs, rice + chicken, or 2 bananas + yogurt).',
              '30–45 mins before lifting (if short on time): Quick carbs like a banana, toast, or sports drink.',
              'Within 1–2 hours after lifting: Eat 30–40g quality protein plus carbs and drink 500+ ml water to replenish glycogen.',
            ],
          );

        case _CoachTopic.cheatMealRecovery:
          return AiCoachResponse(
            headline: 'How to Recover After Overeating / Cheat Meals',
            summary:
                'One high-calorie meal or buffet does not ruin your progress—most of the next-day scale jump is temporary water and sodium retention.',
            macroFocus: 'Rule: Never Starve Tomorrow — Return to Normal Targets',
            actionItems: const [
              'Do NOT skip meals or crash-diet the next day, which often triggers another binge cycle.',
              'Resume your normal calorie and protein targets immediately, prioritize lean protein and high-volume veggies, and drink plenty of water.',
              'Add an extra 2,000–3,000 steps or a light cardio session over the next couple of days.',
            ],
          );

        case _CoachTopic.sleepRecovery:
          return AiCoachResponse(
            headline: 'Sleep & Training When Sleep-Deprived',
            summary:
                'Sleep is when muscle protein synthesis, growth hormone release, and nervous system recovery peak.',
            macroFocus:
                'Target: 7–9 Hours Sleep • Scale Volume by 15–20% if Exhausted',
            actionItems: const [
              'Aim for 7–9 hours of quality sleep; chronic <6 hours lowers strength output and increases cravings.',
              'If training after a poor night of sleep: Keep the weight moderately heavy, drop 1–2 accessory sets, and skip training to failure.',
              'Avoid heavy caffeine late in the afternoon so you do not compound sleep debt.',
            ],
          );

        case _CoachTopic.workoutLift:
          return AiCoachResponse(
            headline: 'Progressive Overload & Strength Plan ($goal)',
            summary:
                'Keep compound lifts heavy with strict form, and only add weight once you hit the top of your target rep range cleanly across all working sets.',
            macroFocus:
                'Today: ${calories.toStringAsFixed(0)} kcal • ${proteinG.toStringAsFixed(0)}g Protein logged',
            actionItems: const [
              'Use double progression: hit all target reps (e.g., 3x6–8) with 1–2 reps in reserve before adding weight next session.',
              'Prioritize primary compound lifts first (incline press, rows, squats, RDLs/deadlifts) before isolation accessories.',
              'Log every working set in FitTrack so you always know the exact weight and reps to beat next week.',
            ],
          );

        case _CoachTopic.pinoyMeal:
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

        case _CoachTopic.recoveryHydration:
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
                  : 'Maintain steady water intake and add electrolytes if you sweated heavily.',
              'Include 30–40g lean protein and carbs (rice, banana, or oats) in your post-workout meal.',
              'Log your post-workout meal immediately in FitTrack so your remaining evening macro budget stays accurate.',
            ],
          );

        case _CoachTopic.weightGoal:
          return AiCoachResponse(
            headline: 'Bodyweight & $goal Guidance',
            summary:
                'Weekly bodyweight averages matter more than single-day scale fluctuations from water, glycogen, or sodium.',
            macroFocus:
                'Logged today: ${calories.toStringAsFixed(0)} kcal • ${proteinG.toStringAsFixed(0)}g Protein',
            actionItems: [
              'Weigh in under consistent conditions (morning, after bathroom, before eating) and log in the Progress tab.',
              'Keep daily protein steady (~140g+) so weight changes favor lean tissue over muscle loss.',
              'Adjust calories gradually (150–250 kcal) only if your 2-week trend stalls.',
            ],
          );

        case _CoachTopic.motivation:
          return AiCoachResponse(
            headline: 'Stay Locked In ($goal)',
            summary:
                'Consistency beats perfection—even an average day logged honestly keeps momentum alive.',
            macroFocus:
                'Today: ${calories.toStringAsFixed(0)} kcal • ${proteinG.toStringAsFixed(0)}g Protein • $waterMl ml Water',
            actionItems: const [
              'Focus on one controllable win right now: hit your next protein serving or drink a glass of water.',
              'Show up for your scheduled session even if you scale volume slightly on low-energy days.',
            ],
          );

        case _CoachTopic.macroCheckIn:
        case _CoachTopic.general:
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

    // Tagalog / Taglish responses
    switch (topic) {
      case _CoachTopic.greeting:
        return AiCoachResponse(
          headline: 'Kumusta! Handa na ang Coach ($goal)',
          summary:
              'Ngayong araw ay naka-log ka na ng ${calories.toStringAsFixed(0)} kcal, ${proteinG.toStringAsFixed(1)}g protein, at $waterMl ml tubig ($foodsText).',
          macroFocus:
              '${calories.toStringAsFixed(0)} kcal • ${proteinG.toStringAsFixed(0)}g P • ${carbsG.toStringAsFixed(0)}g C • ${fatG.toStringAsFixed(0)}g F',
          actionItems: const [
            'Magtanong kahit beginner, intermediate, o advanced topic: splits, sets/reps, creatine/whey, cardio, tiyan/fat loss, plateau/deload, o Pinoy meals.',
            'Mag-type sa Tagalog o English at sasagot ako base sa live stats mo.',
          ],
        );

      case _CoachTopic.thanks:
        return AiCoachResponse(
          headline: 'Walang Anuman!',
          summary:
              'Tuloy-tuloy lang sa $goal plan mo—mas malinaw ang gabay kapag laging updated ang logs mo.',
          macroFocus:
              'Naka-log ngayon: ${calories.toStringAsFixed(0)} kcal • ${proteinG.toStringAsFixed(0)}g Protein',
          actionItems: const [
            'I-log lang palagi ang kain, tubig, at sets mo para sakto lagi ang computation.',
          ],
        );

      case _CoachTopic.capabilities:
        return AiCoachResponse(
          headline: 'Mga Pwedeng Itanong (Beginner to Advanced)',
          summary:
              'Sasagot ako gamit ang keywords sa tanong mo at live data sa FitTrack sa Tagalog o English.',
          macroFocus: 'Goal: $goal • Live Macro at Hydration Aware',
          actionItems: const [
            'Beginner: "baguhan split", "ilang sets at reps", "masakit katawan", "whey o creatine", "cardio muna o buhat", "paano paliitin ang tiyan"',
            'Intermediate: "recomp", "cut o bulk", "carbs at fats", "kakainin bago/pagkatapos mag-gym", "napasobra kain", "plateau"',
            'Advanced: "kailan mag-deload", "failure / RPE", "weekly volume", "lagging muscle", "kulang sa tulog / puyat"',
          ],
        );

      case _CoachTopic.proteinOnly:
        return AiCoachResponse(
          headline: 'Breakdown ng Protein Mo Ngayon',
          summary: proteinGap > 0
              ? 'Naka-${proteinG.toStringAsFixed(1)}g protein ka na ngayong araw kumpara sa ~${targetProteinG.toStringAsFixed(0)}g target (${proteinGap.toStringAsFixed(0)}g pa ang kulang).'
              : 'Solid! Naka-${proteinG.toStringAsFixed(1)}g protein ka na ngayong araw at naabot mo na ang ~${targetProteinG.toStringAsFixed(0)}g target.',
          macroFocus: proteinGap > 0
              ? '${proteinG.toStringAsFixed(0)}g / ${targetProteinG.toStringAsFixed(0)}g P • ~${proteinGap.toStringAsFixed(0)}g pa kulang'
              : '${proteinG.toStringAsFixed(0)}g / ${targetProteinG.toStringAsFixed(0)}g P • Hit na',
          actionItems: [
            proteinGap > 0
                ? 'Magdagdag ng ~150g chicken breast (~40g P), 1 latang tuna in water (~25–30g P), o 3–4 itlog (~18–24g P) para mapunan ang ${proteinGap.toStringAsFixed(0)}g gap.'
                : 'Panatilihing balanse ang natitirang kain at isama ang gulay sa bawat meal.',
            'Kabuuang naka-log today: ${calories.toStringAsFixed(0)} kcal (${carbsG.toStringAsFixed(0)}g C • ${fatG.toStringAsFixed(0)}g F).',
          ],
        );

      case _CoachTopic.supplements:
        return AiCoachResponse(
          headline: 'Gabay sa Supplements: Whey, Creatine at Pre-Workout',
          summary:
              'Dagdag tulong lang ang supplements kapag maayos na ang daily calories, protein (${proteinG.toStringAsFixed(0)}g naka-log today), at tulog mo.',
          macroFocus: 'Unahin: Whole Food > Creatine Monohydrate > Whey Protein',
          actionItems: const [
            'Creatine Monohydrate: Uminom ng 3–5g araw-araw (kahit anong oras, may tubig o kasabay ng kain)—hindi kailangan ng loading phase.',
            'Whey Protein: Convenient na protein source lang (~20–25g/scoop) kung kulang ang nakain mong manok, isda, itlog, o tokwa.',
            'Pre-Workout: Optional caffeine (100–200 mg) 30 mins bago magbuhat; iwasan sa gabi para hindi masira ang tulog at recovery.',
          ],
        );

      case _CoachTopic.cardioTiming:
        return AiCoachResponse(
          headline: 'Cardio vs. Buhat: Ano ang Dapat Unahin?',
          summary:
              'Unahin ang weight training habang malakas pa ang katawan at puno ang energy, tapos isunod ang cardio pagkatapos o sa rest day.',
          macroFocus: 'Tamang Order: Heavy Lifts Muna → 10–25 min Cardio Pagkatapos',
          actionItems: [
            'Bakit buhat muna: Nakakabawas ng lakas at quality ng reps ang pagod mula sa matinding cardio bago mag-squat, bench, o deadlift.',
            'Magandang cardio para sa $goal: 10–20 mins incline treadmill walk pagkatapos magbuhat o 7,000–10,000 steps araw-araw.',
            'Dagdag inom ng tubig ($waterMl ml naka-log today) kapag nagdadagdag ng cardio.',
          ],
        );

      case _CoachTopic.bellyFatSpotReduction:
        return AiCoachResponse(
          headline: 'Paano Paliitin ang Tiyan / Belly Fat',
          summary:
              'Walang spot reduction—hindi natutunaw ang taba sa tiyan sa sit-ups lang; nababawasan ito sa buong katawan gamit ang consistent calorie deficit at buhat.',
          macroFocus:
              'Naka-log ngayon: ${calories.toStringAsFixed(0)} kcal • ${proteinG.toStringAsFixed(0)}g Protein',
          actionItems: const [
            'Mag-maintain ng tamang calorie deficit (300–500 kcal mas mababa sa TDEE) para tuloy-tuloy ang bawas ng taba.',
            'Panatilihing mataas ang protein (~1.6–2.2g/kg) at tuloy ang buhat para taba ang mawala, hindi muscle.',
            'Mag-train ng abs 2–3x/week (cable crunches, hanging leg raises, planks) para lumitaw ang core kapag bumaba na ang body fat.',
          ],
        );

      case _CoachTopic.beginnerStartSplit:
        return AiCoachResponse(
          headline: 'Workout Split at Schedule para sa Baguhan',
          summary:
              'Mag-umpisa sa 3 hanggang 4 na araw ng buhat kada linggo para matutunan nang maayos ang form at may sapat na pahinga ang muscles.',
          macroFocus: 'Recommended: 3x Full Body o 4x Upper/Lower Split',
          actionItems: const [
            '3 Days/Week (Mon/Wed/Fri): Full Body workout (squat/leg press, bench/push-ups, rows, shoulder press, RDL).',
            '4 Days/Week (Mon/Tue/Thu/Fri): Upper / Lower split—2x natatamaan bawat muscle group kada linggo at may built-in rest days.',
            'Unahin ang kontroladong form sa unang 4–8 linggo bago maghabol ng mabibigat na timbang.',
          ],
        );

      case _CoachTopic.setsRepsRest:
        return AiCoachResponse(
          headline: 'Tamang Sets, Reps at Pahinga sa Pagitan ng Sets',
          summary:
              'Ibagay ang reps at rest time sa klase ng exercise para buo ang lakas sa bawat working set.',
          macroFocus:
              'Compounds: 3–4×6–10 (2–3m rest) • Isolations: 2–3×10–15 (90s rest)',
          actionItems: const [
            'Heavy Compounds (bench, squat, deadlift, rows): 3–4 working sets ng 5–10 reps, at 2–3 minutong pahinga.',
            'Isolation Exercises (curls, lateral raises, leg extensions): 2–3 sets ng 10–15 reps, at 60–90 segundong pahinga.',
            'Pumili ng bigat kung saan bumabagal na ang huling 2 reps pero malinis pa rin ang form.',
          ],
        );

      case _CoachTopic.sorenessDoms:
        return AiCoachResponse(
          headline: 'Masakit ang Katawan (DOMS): Buhat Pa Rin Ba?',
          summary:
              'Normal ang muscle soreness (DOMS) lalo na sa baguhan o bagong exercise, pero hindi basehan ang sakit para masabing epektibo ang workout.',
          macroFocus:
              'Recovery check: ${proteinG.toStringAsFixed(0)}g Protein • $waterMl ml Tubig today',
          actionItems: const [
            'Kung mild hanggang moderate lang ang ngalay: Pwedeng mag-workout—mag-warm up nang 5–10 mins at ibang muscle group muna ang i-train.',
            'Kung sobrang sakit o hirap igalaw: Mag-active recovery muna (lakad-lakad, light stretching) at ipahinga ang masakit na muscle.',
            'Uminom ng sapat na tubig, kumain ng protein, at matulog ng 7–8 oras.',
          ],
        );

      case _CoachTopic.plateauDeload:
        return AiCoachResponse(
          headline: 'Kapag Hindi na Tumataas ang Buhat (Plateau & Deload)',
          summary:
              'Kapag 2+ linggo nang steady ang buhat o mabigat na sa pakiramdam kahit warm-up pa lang, fatigue na ang pumipigil sa lakas mo.',
          macroFocus:
              'Deload Week: Bawasan ang Sets ng 40–50% at Bigat ng 10–15%',
          actionItems: const [
            'Senyales na kailangan ng deload: Bumababa ang reps, sumasakit ang joints/tendons, at laging pagod.',
            'Para malampasan ang plateau: Gamitin ang double progression, dagdagan ang pahinga sa 2–3 mins sa heavy sets, at i-check kung sapat ang kain at tulog.',
            'Pagkatapos ng 1 linggong deload, balik ulit sa normal na timbang nang mas malakas.',
          ],
        );

      case _CoachTopic.volumeRpeFailure:
        return AiCoachResponse(
          headline: 'Weekly Volume, RPE/RIR at Training to Failure',
          summary:
              'Pinaka-optimal ang 10–20 hard sets per muscle group kada linggo, habang nagtitira ng 1–2 reps in reserve (RIR) sa heavy compounds.',
          macroFocus:
              'Compounds: 1–2 RIR (RPE 8–9) • Isolations: 0–1 RIR (RPE 9–10)',
          actionItems: const [
            'Huwag laging i-sagad sa failure ang squats, deadlifts, at heavy bench—magtira ng 1–2 reps para iwas injury at CNS burnout.',
            'Itira ang true failure o drop sets sa huling set ng isolation exercises (lateral raises, curls, pushdowns).',
            'Hatiin ang 10–20 weekly sets sa 2 sessions per week per muscle group para mas mataas ang quality ng bawat set.',
          ],
        );

      case _CoachTopic.laggingMuscle:
        return AiCoachResponse(
          headline: 'Paano Palakihin ang Lagging / Mahinang Muscle',
          summary:
              'Para humabol ang lagging body part (upper chest, side/rear delts, likod, arms, o calves), unahin ito sa simula ng workout habang fresh pa.',
          macroFocus: 'Rule: Unahin sa Session + Dagdag ng 2–4 Weekly Sets',
          actionItems: const [
            'Exercise order: Ilagay sa pinakaunang exercise ng session ang lagging muscle (hal. incline press bago flat bench, o lateral raises sa simula).',
            'Volume focus: Magdagdag ng 2–4 quality sets per week sa weak point at panatilihin muna sa maintenance volume (6–10 sets/week) ang ibang muscles.',
            'Kontrolin ang pagbaba ng timbang (2–3 seconds eccentric) para mas ramdam ang tension.',
          ],
        );

      case _CoachTopic.cutBulkRecomp:
        return AiCoachResponse(
          headline: 'Cut vs. Lean Bulk vs. Body Recomposition',
          summary:
              'Calorie intake ang nagdidikta kung bababa o tataas ang timbang, habang buhat at protein ang nagsisigurong muscle ang napapangalagaan.',
          macroFocus:
              'Active Phase: $goal (${calories.toStringAsFixed(0)} kcal naka-log today)',
          actionItems: const [
            'Cut (-300 to -500 kcal/day): Kung gusto mong bawasan ang body fat; panatilihing mataas ang protein (~2.0g/kg) at tuloy ang heavy lifting.',
            'Lean Bulk (+200 to +300 kcal/day): Kung lean ka na at gusto mong magdagdag ng muscle size at lakas nang konti lang ang dagdag na taba.',
            'Body Recomp (~Maintenance o -200 kcal): Pinakaepektibo sa baguhan, nagbabalik-gym, o mas mataas pa ang body fat.',
          ],
        );

      case _CoachTopic.macroSplitCarbsFat:
        return AiCoachResponse(
          headline: 'Tamang Hati ng Carbs at Fats',
          summary:
              'Ngayong araw ay naka-log ka na ng ${carbsG.toStringAsFixed(1)}g carbs at ${fatG.toStringAsFixed(1)}g fat kasama ng ${proteinG.toStringAsFixed(1)}g protein.',
          macroFocus:
              'Today: ${proteinG.toStringAsFixed(0)}g P • ${carbsG.toStringAsFixed(0)}g C • ${fatG.toStringAsFixed(0)}g F',
          actionItems: const [
            'Step 1 (Protein): Unahin ang ~1.6–2.2g/kg bodyweight para sa muscle repair at pagkabusog.',
            'Step 2 (Healthy Fats): Maglaan ng ~0.7–1.0g/kg fats (itlog, isda, mani, konting oil) para sa hormones—huwag ibababa nang sobra.',
            'Step 3 (Carbs): Ang natitirang calories ay ilaan sa carbs (kanin, oats, saging, patatas) para may lakas sa buhat.',
          ],
        );

      case _CoachTopic.prePostWorkoutMeal:
        return AiCoachResponse(
          headline: 'Kakainin Bago at Pagkatapos Mag-Gym',
          summary:
              'Pinakamahalaga pa rin ang kabuuang calories at protein sa buong araw, pero malaking tulong sa lakas at recovery ang tamang pre/post-workout meal.',
          macroFocus:
              'Pre: Carbs + Lean Protein • Post: 30–40g Protein + Carbs + Tubig',
          actionItems: const [
            '1–2 oras bago mag-gym: Kumain ng carbs + lean protein (hal. kanin + manok/itlog, oats + whey, o saging).',
            '30–45 mins bago magbuhat (kung nagmamadali): Magaan na carbs tulad ng 1–2 saging o tinapay.',
            'Pagkatapos mag-gym: Kumain ng 30–40g protein + carbs at uminom ng 500+ ml tubig para mabilis ang recovery.',
          ],
        );

      case _CoachTopic.cheatMealRecovery:
        return AiCoachResponse(
          headline: 'Bawi Pagkatapos Mapasobra sa Kain / Buffet',
          summary:
              'Hindi masisira ng isang kainan o samgyup ang progress mo—tubig at alat lang ang karamihan sa biglang taas ng timbang kinabukasan.',
          macroFocus: 'Rule: Huwag Mag-Starve Kinabukasan — Balik Agad sa Target',
          actionItems: const [
            'Huwag mag-skip ng kain kinabukasan dahil mas nakakatrigger lang iyan ng gutom at overeating ulit.',
            'Bumalik agad sa normal calorie at protein target, magdagdag ng gulay at tubig, at iwasan muna ang sobrang maalat.',
            'Magdagdag ng 2,000–3,000 steps o magaan na cardio sa susunod na 1–2 araw.',
          ],
        );

      case _CoachTopic.sleepRecovery:
        return AiCoachResponse(
          headline: 'Tulog at Buhat Kapag Puyat',
          summary:
              'Sa tulog nangyayari ang pinakamalaking bahagi ng muscle recovery at pagbalik ng lakas ng nervous system.',
          macroFocus:
              'Target: 7–9 Oras na Tulog • Bawasan ang Sets Kung Puyat',
          actionItems: const [
            'Mag-target ng 7–9 oras na tulog; kapag laging kulang sa 6 na oras, bumababa ang lakas at tumataas ang cravings.',
            'Kung puyat pero magbubuhat: Bawasan ng 1–2 sets ang workout at huwag munang mag-failure sa heavy lifts.',
            'Iwasan ang kape o pre-workout sa hapon/gabi para makabawi agad sa tulog.',
          ],
        );

      case _CoachTopic.workoutLift:
        return AiCoachResponse(
          headline: 'Progressive Overload Gabay ($goal)',
          summary:
              'Panatilihing malinis ang form sa compound lifts at magdagdag lang ng bigat kapag naabot na ang pinakamataas na target reps sa lahat ng working sets.',
          macroFocus:
              'Ngayon: ${calories.toStringAsFixed(0)} kcal • ${proteinG.toStringAsFixed(0)}g Protein naka-log',
          actionItems: const [
            'Gamitin ang double progression: kapag naabot ang target reps (hal. 3x6–8) nang may 1–2 reps in reserve, magdagdag ng timbang sa susunod na session.',
            'Unahin ang compound lifts (incline press, rows, squats, RDLs/deadlifts) bago ang accessories.',
            'I-log bawat set sa FitTrack para alam mo ang eksaktong bigat at reps na lalampasan sa susunod.',
          ],
        );

      case _CoachTopic.pinoyMeal:
        return AiCoachResponse(
          headline: 'High-Protein Budget Pinoy Meal Idea',
          summary:
              'Ang simpleng lutong bahay na naka-anchor sa lean protein at gulay ay nakakatulong bumusog nang hindi lumalampas sa calorie target.',
          macroFocus: 'Target: ~450 kcal | 42g Protein | 45g Carbs | 9g Fat',
          actionItems: const [
            '150g inihaw o air-fried na chicken breast (o 1 latang tuna in water + 2 nilagang itlog) para sa ~38–42g protein.',
            'Ipares sa 1 cup kanin (~200 kcal) at nilagang kangkong, okra, o talong.',
            'Iwasan ang matatamis/mamantikang sawsawan; calamansi, toyo, at sili lang para tipid sa calories.',
          ],
        );

      case _CoachTopic.recoveryHydration:
        return AiCoachResponse(
          headline: 'Recovery at Hydration Check',
          summary:
              'Nakainom ka na ng $waterMl ml tubig at naka-${proteinG.toStringAsFixed(1)}g protein ngayong araw.',
          macroFocus: remainingWater > 0
              ? 'Uminom pa ng ~$remainingWater ml tubig ngayong araw'
              : 'Naabot na ang 2,500 ml daily water target!',
          actionItems: [
            remainingWater > 0
                ? 'Hati-hatiin ang $remainingWater ml tubig sa natitirang oras mo today, lalo na pagkatapos mag-workout.'
                : 'Panatilihing tuloy-tuloy ang inom ng tubig lalo na kung pinagpawisan nang husto.',
            'Maglagay ng 30–40g protein at carbs (kanin, saging, o oats) sa post-workout meal.',
            'I-log agad ang kinain mo sa FitTrack para accurate ang natitirang macros sa gabi.',
          ],
        );

      case _CoachTopic.weightGoal:
        return AiCoachResponse(
          headline: 'Gabay sa Timbang at $goal',
          summary:
              'Mas mahalaga ang weekly trend ng timbang kaysa sa araw-araw na pagbabago dulot ng tubig o alat sa pagkain.',
          macroFocus:
              'Naka-log ngayon: ${calories.toStringAsFixed(0)} kcal • ${proteinG.toStringAsFixed(0)}g Protein',
          actionItems: [
            'Magtimbang sa parehong oras (sa umaga bago kumain) at i-log sa Progress tab.',
            'Panatilihing mataas ang protein intake para mapangalagaan ang muscle mass.',
            'Mag-adjust ng calories (150–250 kcal) kung hindi gumagalaw ang trend sa loob ng 2 linggo.',
          ],
        );

      case _CoachTopic.motivation:
        return AiCoachResponse(
          headline: 'Tuloy Lang ang Laban ($goal)',
          summary:
              'Hindi kailangang perpekto araw-araw—ang mahalaga ay hindi ka tumitigil mag-log at bumabalik ka.',
          macroFocus:
              'Ngayon: ${calories.toStringAsFixed(0)} kcal • ${proteinG.toStringAsFixed(0)}g Protein • $waterMl ml Tubig',
          actionItems: const [
            'Simulan sa isang maliit na panalo ngayon: kumpletuhin ang protein sa susunod na kain o uminom ng tubig.',
            'Pumasok pa rin sa workout kahit ibaba muna nang konti ang volume kung pagod.',
          ],
        );

      case _CoachTopic.macroCheckIn:
      case _CoachTopic.general:
        return AiCoachResponse(
          headline: 'Daily Macro Check-In ($goal)',
          summary:
              'Naka-log ka na ngayon ng ${calories.toStringAsFixed(0)} kcal (${proteinG.toStringAsFixed(1)}g P / ${carbsG.toStringAsFixed(1)}g C / ${fatG.toStringAsFixed(1)}g F) at $waterMl ml tubig.',
          macroFocus: proteinGap > 0
              ? 'Kailangan pa ng ~${proteinGap.toStringAsFixed(0)}g protein bago matulog'
              : 'Solid! Naabot mo ang magandang protein intake today!',
          actionItems: [
            proteinGap > 0
                ? 'Maglagay ng 150g chicken breast, 3–4 itlog, o 200g tokwa sa susunod na kain para mapunan ang ${proteinGap.toStringAsFixed(0)}g protein gap.'
                : 'Panatilihing balanse ang susunod na kain gamit ang gulay at kontroladong mantika.',
            'Iayon ang dami ng kanin sa $goal phase mo (1 cup kada kain para sa cut/recomp, 1.5–2 cups sa mabibigat na lower-body days).',
            'Mag-target ng kahit 2,500 ml tubig araw-araw para sa lakas at pagkabusog.',
          ],
        );
    }
  }
}