enum BiologicalSex {
  male('Male'),
  female('Female');

  final String label;
  const BiologicalSex(this.label);
}

enum ActivityLevel {
  sedentary('Sedentary', 'Little or no structured exercise', 1.2),
  lightlyActive('Lightly Active', 'Light exercise 1–3 days/week', 1.375),
  moderatelyActive('Moderately Active', 'Moderate training 3–5 days/week', 1.55),
  veryActive('Very Active', 'Hard training 6–7 days/week', 1.725),
  extraActive('Extra Active', 'Intense daily training or physical labor', 1.9);

  final String label;
  final String description;
  final double multiplier;
  const ActivityLevel(this.label, this.description, this.multiplier);
}

enum FitnessGoal {
  weightLoss('Weight Loss', 'Controlled calorie deficit while preserving muscle'),
  maintenance('Weight Maintenance', 'Sustain current body weight and performance'),
  weightGain('Weight Gain', 'Lean calorie surplus for hypertrophy and strength');

  final String label;
  final String description;
  const FitnessGoal(this.label, this.description);
}