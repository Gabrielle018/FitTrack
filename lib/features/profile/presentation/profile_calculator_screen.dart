import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/ft_card.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../calculator/domain/fitness_enums.dart';
import '../providers/user_metrics_provider.dart';

class ProfileCalculatorScreen extends ConsumerStatefulWidget {
  const ProfileCalculatorScreen({super.key});

  @override
  ConsumerState<ProfileCalculatorScreen> createState() =>
      _ProfileCalculatorScreenState();
}

class _ProfileCalculatorScreenState
    extends ConsumerState<ProfileCalculatorScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _ageController;
  late final TextEditingController _heightController;
  late final TextEditingController _weightController;

  late BiologicalSex _selectedSex;
  late ActivityLevel _selectedActivity;
  late FitnessGoal _selectedGoal;
  String? _errorMessage;
  bool _hydratedFromState = false;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(userMetricsProvider);
    _nameController = TextEditingController(text: initial.displayName);
    _ageController =
        TextEditingController(text: initial.input.ageYears.toString());
    _heightController =
        TextEditingController(text: initial.input.heightCm.toStringAsFixed(1));
    _weightController =
        TextEditingController(text: initial.input.weightKg.toStringAsFixed(1));
    _selectedSex = initial.input.sex;
    _selectedActivity = initial.input.activityLevel;
    _selectedGoal = initial.input.goal;
  }

  void _syncControllersFromState(UserProfileMetricsState state) {
    if (_hydratedFromState || state.lastSyncedLabel == null) return;
    _hydratedFromState = true;
    _nameController.text = state.displayName;
    _ageController.text = state.input.ageYears.toString();
    _heightController.text = state.input.heightCm.toStringAsFixed(1);
    _weightController.text = state.input.weightKg.toStringAsFixed(1);
    setState(() {
      _selectedSex = state.input.sex;
      _selectedActivity = state.input.activityLevel;
      _selectedGoal = state.input.goal;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _recalculateAndSave() async {
    final age = int.tryParse(_ageController.text.trim());
    final height = double.tryParse(_heightController.text.trim());
    final weight = double.tryParse(_weightController.text.trim());

    if (age == null || height == null || weight == null) {
      setState(() {
        _errorMessage =
            'Please enter valid numbers for age, height, and weight.';
      });
      return;
    }

    final validationError = ref.read(userMetricsProvider.notifier).updateMetrics(
          displayName: _nameController.text,
          sex: _selectedSex,
          ageYears: age,
          heightCm: height,
          weightKg: weight,
          activityLevel: _selectedActivity,
          goal: _selectedGoal,
        );

    if (validationError != null) {
      setState(() => _errorMessage = validationError);
      return;
    }

    setState(() => _errorMessage = null);
    final syncError =
        await ref.read(userMetricsProvider.notifier).saveCurrentToCloud();

    if (!mounted) return;

    if (syncError != null) {
      setState(() => _errorMessage = syncError);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Targets recalculated and saved to Supabase!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _signOut() async {
    try {
      await ref.read(authServiceProvider).signOut();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final metricsState = ref.watch(userMetricsProvider);
    _syncControllersFromState(metricsState);
    final result = metricsState.result;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile & Calculation Engine'),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            onPressed: _signOut,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                if (metricsState.lastSyncedLabel != null) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      metricsState.lastSyncedLabel!,
                      style: const TextStyle(
                        color: AppColors.primaryAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                FtCard(
                  borderColor: AppColors.primaryAccent.withValues(alpha: 0.45),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Calculated Daily Targets',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryAccent
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Mifflin-St Jeor',
                              style: TextStyle(
                                color: AppColors.primaryAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricTile(
                              label: 'BMI',
                              value: result.bmi.toStringAsFixed(1),
                              sublabel: result.bmiCategory,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _MetricTile(
                              label: 'BMR',
                              value: '${result.bmr.round()}',
                              sublabel: 'kcal/day at rest',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _MetricTile(
                              label: 'TDEE',
                              value: '${result.tdee.round()}',
                              sublabel: 'maintenance kcal',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.secondaryBackground,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Recommended Intake',
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${result.recommendedCalories} kcal / day',
                              style: const TextStyle(
                                color: AppColors.primaryAccent,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _MacroBadge(
                                  label: 'Protein',
                                  value: '${result.macros.proteinGrams}g',
                                  color: AppColors.proteinColor,
                                ),
                                _MacroBadge(
                                  label: 'Carbs',
                                  value: '${result.macros.carbsGrams}g',
                                  color: AppColors.carbsColor,
                                ),
                                _MacroBadge(
                                  label: 'Fat',
                                  value: '${result.macros.fatGrams}g',
                                  color: AppColors.fatColor,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (result.safetyFloorApplied) ...[
                        const SizedBox(height: 10),
                        const Text(
                          'Safety floor applied: Calorie target was raised to the minimum safe threshold for your profile.',
                          style: TextStyle(
                            color: AppColors.warning,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      const Text(
                        'Note: BMR, TDEE, and BMI are mathematical estimates—not laboratory measurements. BMI does not distinguish muscle mass from body fat.',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 11.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FtCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Personal Metrics & Goal',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _nameController,
                        decoration: _inputDecoration('Display Name'),
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<BiologicalSex>(
                        segments: BiologicalSex.values
                            .map(
                              (sex) => ButtonSegment<BiologicalSex>(
                                value: sex,
                                label: Text(sex.label),
                              ),
                            )
                            .toList(),
                        selected: {_selectedSex},
                        onSelectionChanged: (selection) {
                          setState(() => _selectedSex = selection.first);
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _ageController,
                              keyboardType: TextInputType.number,
                              decoration: _inputDecoration('Age (yrs)'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _heightController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: _inputDecoration('Height (cm)'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _weightController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: _inputDecoration('Weight (kg)'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<ActivityLevel>(
                        initialValue: _selectedActivity,
                        dropdownColor: AppColors.secondaryBackground,
                        decoration: _inputDecoration('Activity Level'),
                        items: ActivityLevel.values
                            .map(
                              (level) => DropdownMenuItem(
                                value: level,
                                child: Text(
                                    '${level.label} (×${level.multiplier})'),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedActivity = value);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<FitnessGoal>(
                        initialValue: _selectedGoal,
                        dropdownColor: AppColors.secondaryBackground,
                        decoration: _inputDecoration('Fitness Goal'),
                        items: FitnessGoal.values
                            .map(
                              (goal) => DropdownMenuItem(
                                value: goal,
                                child: Text(goal.label),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedGoal = value);
                          }
                        },
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed:
                              metricsState.isSyncing ? null : _recalculateAndSave,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryAccent,
                            foregroundColor: AppColors.onPrimaryAccent,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.cloud_upload_rounded),
                          label: Text(
                            metricsState.isSyncing
                                ? 'Saving to Cloud...'
                                : 'Recalculate & Save Targets',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: AppColors.secondaryBackground,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.cardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.cardBorder),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final String sublabel;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.sublabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.secondaryBackground,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.primaryText,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sublabel,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroBadge extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MacroBadge({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$label $value',
            style: const TextStyle(
              color: AppColors.primaryText,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}