import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../features/nutrition/providers/nutrition_provider.dart';
import '../services/ai_coach_service.dart';
import 'ft_card.dart';

class AiCoachSheet extends ConsumerStatefulWidget {
  final String initialGoal;

  const AiCoachSheet({
    super.key,
    this.initialGoal = 'Body Recomposition',
  });

  @override
  ConsumerState<AiCoachSheet> createState() => _AiCoachSheetState();
}

class _AiCoachSheetState extends ConsumerState<AiCoachSheet> {
  final _questionController = TextEditingController();
  final _service = AiCoachService();

  bool _isLoading = false;
  String? _errorText;
  AiCoachResponse? _response;

  static const _quickPrompts = [
    'Review my macros today and tell me what to adjust for dinner.',
    'Suggest a budget high-protein Pinoy meal under 500 kcal.',
    'How should I progress my Upper/Lower compound lifts this week?',
    'Give me a post-workout recovery and hydration checklist.',
  ];

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _submit([String? presetQuestion]) async {
    final query = (presetQuestion ?? _questionController.text).trim();
    if (query.isEmpty) {
      setState(() => _errorText = 'Enter a question or tap a quick prompt.');
      return;
    }

    if (presetQuestion != null) {
      _questionController.text = presetQuestion;
    }

    final nutrition = ref.read(nutritionProvider);

    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    try {
      final result = await _service.askCoach(
        question: query,
        goal: widget.initialGoal,
        calories: nutrition.totalCalories,
        proteinG: nutrition.totalProteinG,
        carbsG: nutrition.totalCarbsG,
        fatG: nutrition.totalFatG,
        waterMl: nutrition.totalWaterMl,
        recentFoods: nutrition.foodLogs.map((e) => e.foodName).toList(),
      );

      if (!mounted) return;
      setState(() {
        _response = result;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.primaryAccent,
                ),
                const SizedBox(width: 8),
                Text(
                  'FitTrack AI Coach',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Uses today\'s logged calories, macros, and meals for tailored workout & nutrition advice.',
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickPrompts.map((prompt) {
                return ActionChip(
                  label: Text(
                    prompt,
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  backgroundColor: AppColors.cardBackground,
                  side: const BorderSide(color: AppColors.cardBorder),
                  onPressed: _isLoading ? null : () => _submit(prompt),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _questionController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Ask about macros, Pinoy meal ideas, or workout progression...',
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
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: const TextStyle(color: AppColors.error, fontSize: 12.5),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isLoading ? null : () => _submit(),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryAccent,
                  foregroundColor: AppColors.onPrimaryAccent,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.psychology_rounded),
                label: Text(
                  _isLoading ? 'Analyzing...' : 'Ask AI Coach',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            if (_response != null) ...[
              const SizedBox(height: 16),
              FtCard(
                borderColor: AppColors.primaryAccent.withValues(alpha: 0.45),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _response!.headline,
                      style: const TextStyle(
                        color: AppColors.primaryAccent,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _response!.summary,
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    if (_response!.macroFocus.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryAccent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Focus: ${_response!.macroFocus}',
                          style: const TextStyle(
                            color: AppColors.primaryAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    if (_response!.actionItems.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ..._response!.actionItems.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '• ',
                                style: TextStyle(
                                  color: AppColors.primaryAccent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  item,
                                  style: const TextStyle(
                                    color: AppColors.primaryText,
                                    fontSize: 12.5,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}