import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/ft_card.dart';
import '../data/open_food_facts_service.dart';
import '../domain/nutrition_models.dart';
import '../providers/nutrition_provider.dart';
import 'barcode_scanner_sheet.dart';
import '../data/meal_photo_scanner_service.dart';
import 'plate_photo_scanner_sheet.dart';
import '../../../shared/widgets/ai_coach_sheet.dart';

class NutritionScreen extends ConsumerStatefulWidget {
  const NutritionScreen({super.key});

  @override
  ConsumerState<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends ConsumerState<NutritionScreen> {
  final _foodNameController = TextEditingController();
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();
  final _presetSearchController = TextEditingController();

  String _selectedMealType = 'breakfast';
  String _selectedPresetCategory = 'All';
  String _presetSearchQuery = '';
  String? _errorText;

  static const _mealTypes = ['breakfast', 'lunch', 'dinner', 'snack'];
  static const _presetCategories = [
    'All',
    'Protein',
    'Carbs',
    'Pinoy Meals',
    'Snacks',
  ];

  @override
  void dispose() {
    _foodNameController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    _presetSearchController.dispose();
    super.dispose();
  }

  List<QuickFoodPreset> get _filteredPresets {
    final query = _presetSearchQuery.trim().toLowerCase();
    return QuickFoodPreset.defaults.where((preset) {
      final matchesCategory = _selectedPresetCategory == 'All' ||
          preset.category == _selectedPresetCategory;
      final matchesQuery =
          query.isEmpty || preset.name.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  Future<void> _submitCustomFood() async {
    final name = _foodNameController.text.trim();
    final calories = double.tryParse(_caloriesController.text.trim());
    final protein = double.tryParse(_proteinController.text.trim()) ?? 0;
    final carbs = double.tryParse(_carbsController.text.trim()) ?? 0;
    final fat = double.tryParse(_fatController.text.trim()) ?? 0;

    if (name.isEmpty) {
      setState(() => _errorText = 'Enter a food or meal name.');
      return;
    }
    if (calories == null ||
        calories < 0 ||
        protein < 0 ||
        carbs < 0 ||
        fat < 0) {
      setState(() => _errorText = 'Enter valid non-negative macro numbers.');
      return;
    }

    setState(() => _errorText = null);

    final err = await ref.read(nutritionProvider.notifier).logFood(
          mealType: _selectedMealType,
          foodName: name,
          calories: calories,
          proteinG: protein,
          carbsG: carbs,
          fatG: fat,
        );

    if (!mounted) return;
    if (err != null) {
      setState(() => _errorText = err);
      return;
    }

    _foodNameController.clear();
    _caloriesController.clear();
    _proteinController.clear();
    _carbsController.clear();
    _fatController.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Logged "$name" to $_selectedMealType.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _logPreset(QuickFoodPreset preset) async {
    final err = await ref.read(nutritionProvider.notifier).logFood(
          mealType: preset.defaultMealType,
          foodName: preset.name,
          calories: preset.calories,
          proteinG: preset.proteinG,
          carbsG: preset.carbsG,
          fatG: preset.fatG,
        );

    if (!mounted) return;
    if (err != null) {
      setState(() => _errorText = err);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text('Added ${preset.name} (+${preset.calories.toInt()} kcal)'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _logWater(int amountMl) async {
    final err = await ref.read(nutritionProvider.notifier).logWater(amountMl);
    if (!mounted || err == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openBarcodeScanner() async {
    final product = await showModalBottomSheet<ScannedFoodProduct>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.secondaryBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const BarcodeScannerSheet(),
    );

    if (!mounted || product == null) return;

    setState(() {
      _errorText = null;
      _foodNameController.text = product.productName;
      _caloriesController.text = product.calories.toStringAsFixed(0);
      _proteinController.text = product.proteinG.toStringAsFixed(1);
      _carbsController.text = product.carbsG.toStringAsFixed(1);
      _fatController.text = product.fatG.toStringAsFixed(1);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Loaded "${product.productName}" (${product.servingLabel}). Review & tap Log Food Entry.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openPlatePhotoScanner() async {
    final estimate = await showModalBottomSheet<ScannedMealEstimate>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.secondaryBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const PlatePhotoScannerSheet(),
    );

    if (!mounted || estimate == null) return;

    setState(() {
      _errorText = null;
      _foodNameController.text = estimate.foodName;
      _caloriesController.text = estimate.calories.toStringAsFixed(0);
      _proteinController.text = estimate.proteinG.toStringAsFixed(1);
      _carbsController.text = estimate.carbsG.toStringAsFixed(1);
      _fatController.text = estimate.fatG.toStringAsFixed(1);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Filled "${estimate.foodName}" estimate. Adjust if needed & tap Log Food Entry.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nutrition = ref.watch(nutritionProvider);
    final filteredPresets = _filteredPresets;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nutrition & Hydration'),
        actions: [
          IconButton(
            tooltip: 'Scan Food Barcode',
            onPressed: _openBarcodeScanner,
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
          IconButton(
            tooltip: 'Refresh Today',
            onPressed: () => ref
                .read(nutritionProvider.notifier)
                .loadForDate(nutrition.selectedDate),
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'AI Workout & Macro Coach',
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: AppColors.secondaryBackground,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (_) => const AiCoachSheet(),
              );
            },
            icon: const Icon(Icons.auto_awesome_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                // 1. TODAY'S MACRO & HYDRATION SUMMARY CARD
                FtCard(
                  borderColor: AppColors.primaryAccent.withValues(alpha: 0.4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Today\'s Intake',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryAccent
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${nutrition.totalCalories.toStringAsFixed(0)} kcal',
                              style: const TextStyle(
                                color: AppColors.primaryAccent,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _MacroChip(
                              label: 'Protein',
                              value:
                                  '${nutrition.totalProteinG.toStringAsFixed(1)}g',
                              color: AppColors.primaryAccent,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _MacroChip(
                              label: 'Carbs',
                              value:
                                  '${nutrition.totalCarbsG.toStringAsFixed(1)}g',
                              color: const Color(0xFF38BDF8),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _MacroChip(
                              label: 'Fat',
                              value:
                                  '${nutrition.totalFatG.toStringAsFixed(1)}g',
                              color: const Color(0xFFF59E0B),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Divider(color: AppColors.cardBorder),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.water_drop_rounded,
                            color: Color(0xFF38BDF8),
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Water: ${nutrition.totalWaterMl} ml',
                              style: const TextStyle(
                                color: AppColors.primaryText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          OutlinedButton(
                            onPressed: () => _logWater(250),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF38BDF8),
                              side:
                                  const BorderSide(color: AppColors.cardBorder),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('+250ml'),
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton(
                            onPressed: () => _logWater(500),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF38BDF8),
                              side:
                                  const BorderSide(color: AppColors.cardBorder),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('+500ml'),
                          ),
                          if (nutrition.waterLogs.isNotEmpty) ...[
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: 'Undo last water log',
                              onPressed: () => ref
                                  .read(nutritionProvider.notifier)
                                  .removeLatestWaterLog(),
                              icon: const Icon(
                                Icons.undo_rounded,
                                size: 18,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 2. QUICK-ADD PINOY GYM & DIET STAPLES (WITH SEARCH & CATEGORY CHIPS)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Quick-Add Staples',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '${filteredPresets.length} items',
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _presetSearchController,
                  onChanged: (value) =>
                      setState(() => _presetSearchQuery = value),
                  decoration: InputDecoration(
                    hintText: 'Search eggs, chicken, adobo, rice, tuna...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _presetSearchQuery.isNotEmpty
                        ? IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _presetSearchController.clear();
                              setState(() => _presetSearchQuery = '');
                            },
                          )
                        : null,
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.cardBackground,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _presetCategories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final cat = _presetCategories[i];
                      final selected = _selectedPresetCategory == cat;
                      return ChoiceChip(
                        label: Text(cat, softWrap: false),
                        selected: selected,
                        showCheckmark: selected,
                        checkmarkColor: AppColors.onPrimaryAccent,
                        selectedColor: AppColors.primaryAccent,
                        backgroundColor: AppColors.cardBackground,
                        side: BorderSide(
                          color: selected
                              ? AppColors.primaryAccent
                              : AppColors.cardBorder,
                        ),
                        labelPadding:
                            const EdgeInsets.symmetric(horizontal: 10),
                        labelStyle: TextStyle(
                          color: selected
                              ? AppColors.onPrimaryAccent
                              : AppColors.primaryText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedPresetCategory = cat),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                if (filteredPresets.isEmpty)
                  const FtCard(
                    child: Text(
                      'No matching staples found. Try another keyword or log a custom meal below.',
                      style: TextStyle(color: AppColors.secondaryText),
                    ),
                  )
                else
                  SizedBox(
                    height: 92,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: filteredPresets.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final preset = filteredPresets[index];
                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _logPreset(preset),
                          child: Container(
                            width: 195,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.cardBackground,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  preset.category.toUpperCase(),
                                  style: const TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  preset.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.primaryText,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${preset.calories.toInt()} kcal • ${preset.proteinG.toStringAsFixed(0)}g P',
                                  style: const TextStyle(
                                    color: AppColors.primaryAccent,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${preset.carbsG.toStringAsFixed(0)}g C • ${preset.fatG.toStringAsFixed(0)}g F',
                                  style: const TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                const SizedBox(height: 16),

                // 3. CUSTOM MEAL ENTRY FORM
                FtCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Log Custom Meal',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(width: 4),
                          TextButton.icon(
                            onPressed: _openBarcodeScanner,
                            icon: const Icon(
                              Icons.qr_code_scanner_rounded,
                              size: 16,
                            ),
                            label: const Text(
                              'Barcode',
                              style: TextStyle(fontSize: 12),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primaryAccent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                          const SizedBox(width: 2),
                          TextButton.icon(
                            onPressed: _openPlatePhotoScanner,
                            icon: const Icon(
                              Icons.photo_camera_back_rounded,
                              size: 16,
                            ),
                            label: const Text(
                              'Plate',
                              style: TextStyle(fontSize: 12),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primaryAccent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _mealTypes.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, i) {
                            final meal = _mealTypes[i];
                            final selected = _selectedMealType == meal;
                            return ChoiceChip(
                              label: Text(
                                meal[0].toUpperCase() + meal.substring(1),
                                softWrap: false,
                              ),
                              selected: selected,
                              showCheckmark: selected,
                              checkmarkColor: AppColors.onPrimaryAccent,
                              selectedColor: AppColors.primaryAccent,
                              backgroundColor: AppColors.secondaryBackground,
                              side: BorderSide(
                                color: selected
                                    ? AppColors.primaryAccent
                                    : AppColors.cardBorder,
                              ),
                              labelPadding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              labelStyle: TextStyle(
                                color: selected
                                    ? AppColors.onPrimaryAccent
                                    : AppColors.primaryText,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (_) =>
                                  setState(() => _selectedMealType = meal),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _foodNameController,
                        decoration: _inputDecoration('Food / Meal Name'),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _caloriesController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: _inputDecoration('Calories'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _proteinController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: _inputDecoration('Protein (g)'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _carbsController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: _inputDecoration('Carbs (g)'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _fatController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: _inputDecoration('Fat (g)'),
                            ),
                          ),
                        ],
                      ),
                      if (_errorText != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _errorText!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed:
                              nutrition.isSaving ? null : _submitCustomFood,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryAccent,
                            foregroundColor: AppColors.onPrimaryAccent,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.add_circle_rounded),
                          label: Text(
                            nutrition.isSaving ? 'Saving...' : 'Log Food Entry',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),
                Text(
                  'Today\'s Food Log',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),

                if (nutrition.isLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (nutrition.foodLogs.isEmpty)
                  const FtCard(
                    child: Text(
                      'No meals logged today. Tap a quick-add staple or enter a meal above!',
                      style: TextStyle(color: AppColors.secondaryText),
                    ),
                  )
                else
                  ...nutrition.foodLogs.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: FtCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.mealType.toUpperCase(),
                                    style: const TextStyle(
                                      color: AppColors.primaryAccent,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.foodName,
                                    style: const TextStyle(
                                      color: AppColors.primaryText,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${item.calories.toStringAsFixed(0)} kcal • ${item.proteinG.toStringAsFixed(1)}g P • ${item.carbsG.toStringAsFixed(1)}g C • ${item.fatG.toStringAsFixed(1)}g F',
                                    style: const TextStyle(
                                      color: AppColors.secondaryText,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Delete Entry',
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: AppColors.secondaryText,
                              ),
                              onPressed: () => ref
                                  .read(nutritionProvider.notifier)
                                  .removeFoodLog(item.id),
                            ),
                          ],
                        ),
                      ),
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

class _MacroChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MacroChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.secondaryBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}