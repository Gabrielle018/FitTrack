import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/ft_card.dart';
import '../../dashboard/providers/dashboard_demo_provider.dart';
import '../domain/workout_models.dart';
import '../providers/workout_provider.dart';

class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({super.key});

  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen>
    with SingleTickerProviderStateMixin {
  final _titleController = TextEditingController(text: 'Upper Hypertrophy');
  final _durationController = TextEditingController(text: '55');
  final _searchController = TextEditingController();
  final _weightController = TextEditingController(text: '45.0');
  final _repsController = TextEditingController(text: '8');

  late final AnimationController _flowController;
  late final Animation<double> _flowCurve;
  int _flowCycle = 0;

  String _selectedMuscleFilter = 'all';
  String _searchQuery = '';
  ExerciseItem? _selectedExercise;
  String? _errorText;

  static const _muscleFilters = [
    'all',
    'chest',
    'back',
    'legs',
    'shoulders',
    'arms',
    'core',
    'cardio',
  ];

  static const _equipmentOptions = [
    'barbell',
    'dumbbell',
    'cable',
    'machine',
    'bodyweight',
  ];

  @override
  void initState() {
    super.initState();
    _flowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 760),
    );
    _flowCurve = CurvedAnimation(
      parent: _flowController,
      curve: Curves.easeOutCubic,
    );
    _flowController.forward();
  }

  @override
  void dispose() {
    _flowController.dispose();
    _titleController.dispose();
    _durationController.dispose();
    _searchController.dispose();
    _weightController.dispose();
    _repsController.dispose();
    super.dispose();
  }

  Future<void> _triggerWorkoutFlow({bool refreshCloud = true}) async {
    if (!mounted) return;
    setState(() => _flowCycle++);
    _flowController.forward(from: 0);
    if (refreshCloud) {
      await ref.read(workoutProvider.notifier).refreshHistory();
    }
  }

  void _stepWeight(double deltaKg) {
    final current = double.tryParse(_weightController.text.trim()) ?? 0.0;
    final next = (current + deltaKg).clamp(0.0, 999.0);
    _weightController.text = next.toStringAsFixed(1);
    if (_errorText != null) setState(() => _errorText = null);
  }

  void _stepReps(int deltaReps) {
    final current = int.tryParse(_repsController.text.trim()) ?? 0;
    final next = (current + deltaReps).clamp(1, 200);
    _repsController.text = next.toString();
    if (_errorText != null) setState(() => _errorText = null);
  }

  void _addSet(List<ExerciseItem> exercises) {
    final exercise = _selectedExercise ??
        (exercises.isNotEmpty ? exercises.first : null);
    if (exercise == null) return;

    final weight = double.tryParse(_weightController.text.trim());
    final reps = int.tryParse(_repsController.text.trim());

    if (weight == null || weight < 0 || reps == null || reps < 1) {
      setState(() {
        _errorText = 'Enter valid weight (kg >= 0) and reps (>= 1).';
      });
      return;
    }

    setState(() => _errorText = null);
    ref.read(workoutProvider.notifier).addDraftSet(
          exercise: exercise,
          reps: reps,
          weightKg: weight,
        );
  }

  Future<void> _openExercisePickerSheet({
    required List<ExerciseItem> allExercises,
    required ExerciseItem currentSelection,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.secondaryBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ExercisePickerSheet(
        allExercises: allExercises,
        currentSelection: currentSelection,
        selectedExerciseId: _selectedExercise?.id,
        initialMuscleFilter: _selectedMuscleFilter,
        initialSearchQuery: _searchQuery,
        muscleFilters: _muscleFilters,
        onTapCustom: () {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _openCustomExerciseDialog();
          });
        },
        onSelectExercise: (ex, muscle, query) {
          if (!mounted) return;
          setState(() {
            _selectedExercise = ex;
            _selectedMuscleFilter = muscle;
            _searchQuery = query;
            _searchController.text = query;
          });
        },
      ),
    );
  }

  Future<void> _openCustomExerciseDialog() async {
    final nameController = TextEditingController();
    String modalMuscle =
        _selectedMuscleFilter == 'all' ? 'chest' : _selectedMuscleFilter;
    String modalEquipment = 'dumbbell';
    String? modalError;
    bool isSubmitting = false;

    final created = await showDialog<ExerciseItem>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              backgroundColor: AppColors.cardBackground,
              title: const Text('Add Custom Exercise'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: _inputDecoration('Exercise Name'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: modalMuscle,
                      isExpanded: true,
                      dropdownColor: AppColors.secondaryBackground,
                      decoration: _inputDecoration('Muscle Group'),
                      items: _muscleFilters
                          .where((m) => m != 'all')
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text(
                                m[0].toUpperCase() + m.substring(1),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => modalMuscle = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: modalEquipment,
                      isExpanded: true,
                      dropdownColor: AppColors.secondaryBackground,
                      decoration: _inputDecoration('Equipment'),
                      items: _equipmentOptions
                          .map(
                            (eq) => DropdownMenuItem(
                              value: eq,
                              child: Text(
                                eq[0].toUpperCase() + eq.substring(1),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => modalEquipment = val);
                        }
                      },
                    ),
                    if (modalError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        modalError!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          setModalState(() {
                            isSubmitting = true;
                            modalError = null;
                          });
                          try {
                            final item = await ref
                                .read(workoutRepositoryProvider)
                                .createCustomExercise(
                                  name: nameController.text,
                                  muscleGroup: modalMuscle,
                                  equipment: modalEquipment,
                                );
                            ref.invalidate(exerciseLibraryProvider);
                            if (!dialogContext.mounted) return;
                            Navigator.of(dialogContext).pop(item);
                          } catch (e) {
                            setModalState(() {
                              isSubmitting = false;
                              modalError = e
                                  .toString()
                                  .replaceFirst('Exception: ', '');
                            });
                          }
                        },
                  child: Text(isSubmitting ? 'Saving...' : 'Save Exercise'),
                ),
              ],
            );
          },
        );
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      nameController.dispose();
    });

    if (created != null && mounted) {
      setState(() {
        _selectedMuscleFilter = created.muscleGroup;
        _selectedExercise = created;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added "${created.name}" to your exercise library.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _finishWorkout() async {
    final duration = int.tryParse(_durationController.text.trim()) ?? 45;
    final err = await ref.read(workoutProvider.notifier).saveActiveWorkout(
          title: _titleController.text,
          durationMinutes: duration.clamp(1, 600),
        );

    if (!mounted) return;
    if (err != null) {
      setState(() => _errorText = err);
      return;
    }

    setState(() => _errorText = null);
    await ref.read(dashboardDemoProvider.notifier).refreshWeeklyActivity();
    await _triggerWorkoutFlow(refreshCloud: false);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Workout logged and synced to Supabase!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final exercisesAsync = ref.watch(exerciseLibraryProvider);
    final workoutState = ref.watch(workoutProvider);

    final statsBadgeText =
        '${workoutState.activeSets.length} sets • ${workoutState.activeTotalVolumeKg.toStringAsFixed(0)} kg vol';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout Logger'),
        actions: [
          IconButton(
            tooltip: 'Refresh History',
            onPressed: () => _triggerWorkoutFlow(refreshCloud: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              color: AppColors.primaryAccent,
              onRefresh: () => _triggerWorkoutFlow(refreshCloud: true),
              child: AnimatedBuilder(
                animation: _flowCurve,
                builder: (context, _) {
                  final t = _flowCurve.value;

                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                    children: [
                      // ACTIVE WORKOUT BUILDER CARD
                      _WorkoutStaggerBlock(
                        progress: t,
                        start: 0.0,
                        end: 0.62,
                        child: FtCard(
                          borderColor:
                              AppColors.primaryAccent.withValues(alpha: 0.4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Active Session',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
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
                                    child: AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 220),
                                      transitionBuilder: (child, anim) =>
                                          FadeTransition(
                                        opacity: anim,
                                        child: ScaleTransition(
                                          scale: Tween<double>(
                                            begin: 0.92,
                                            end: 1.0,
                                          ).animate(anim),
                                          child: child,
                                        ),
                                      ),
                                      child: Text(
                                        statsBadgeText,
                                        key: ValueKey<String>(statsBadgeText),
                                        style: const TextStyle(
                                          color: AppColors.primaryAccent,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: TextField(
                                      controller: _titleController,
                                      decoration:
                                          _inputDecoration('Session Title'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 1,
                                    child: TextField(
                                      controller: _durationController,
                                      keyboardType: TextInputType.number,
                                      decoration: _inputDecoration('Min'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                height: 38,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _muscleFilters.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (context, i) {
                                    final filter = _muscleFilters[i];
                                    final selected =
                                        _selectedMuscleFilter == filter;
                                    return ChoiceChip(
                                      label: Text(
                                        filter[0].toUpperCase() +
                                            filter.substring(1),
                                        softWrap: false,
                                        overflow: TextOverflow.visible,
                                      ),
                                      selected: selected,
                                      showCheckmark: selected,
                                      checkmarkColor: AppColors.onPrimaryAccent,
                                      selectedColor: AppColors.primaryAccent,
                                      backgroundColor:
                                          AppColors.secondaryBackground,
                                      side: BorderSide(
                                        color: selected
                                            ? AppColors.primaryAccent
                                            : AppColors.cardBorder,
                                      ),
                                      labelPadding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 6,
                                      ),
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      labelStyle: TextStyle(
                                        color: selected
                                            ? AppColors.onPrimaryAccent
                                            : AppColors.primaryText,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      onSelected: (_) {
                                        setState(() {
                                          _selectedMuscleFilter = filter;
                                          _selectedExercise = null;
                                        });
                                      },
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _searchController,
                                      onChanged: (val) => setState(
                                        () => _searchQuery =
                                            val.trim().toLowerCase(),
                                      ),
                                      decoration: _inputDecoration(
                                        'Search exercise...',
                                      ).copyWith(
                                        prefixIcon: const Icon(
                                          Icons.search_rounded,
                                          size: 20,
                                          color: AppColors.secondaryText,
                                        ),
                                        suffixIcon: _searchQuery.isEmpty
                                            ? null
                                            : IconButton(
                                                icon: const Icon(
                                                  Icons.clear_rounded,
                                                  size: 18,
                                                ),
                                                onPressed: () {
                                                  _searchController.clear();
                                                  setState(
                                                    () => _searchQuery = '',
                                                  );
                                                },
                                              ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _WorkoutTactilePress(
                                    onTap: _openCustomExerciseDialog,
                                    child: OutlinedButton.icon(
                                      onPressed: _openCustomExerciseDialog,
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.primaryAccent,
                                        side: const BorderSide(
                                          color: AppColors.cardBorder,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 15,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.add_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Custom'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              exercisesAsync.when(
                                data: (allExercises) {
                                  final filtered = allExercises.where((e) {
                                    final matchesMuscle =
                                        _selectedMuscleFilter == 'all' ||
                                            e.muscleGroup ==
                                                _selectedMuscleFilter;
                                    final matchesSearch = _searchQuery.isEmpty ||
                                        e.name
                                            .toLowerCase()
                                            .contains(_searchQuery) ||
                                        e.equipment
                                            .toLowerCase()
                                            .contains(_searchQuery);
                                    return matchesMuscle && matchesSearch;
                                  }).toList();

                                  if (filtered.isEmpty) {
                                    return const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 12),
                                      child: Text(
                                        'No matching exercises found. Tap "+ Custom" to add your own.',
                                        style: TextStyle(
                                          color: AppColors.secondaryText,
                                          fontSize: 13,
                                        ),
                                      ),
                                    );
                                  }

                                  final currentSelection =
                                      filtered.contains(_selectedExercise)
                                          ? _selectedExercise!
                                          : filtered.first;

                                  return Column(
                                    children: [
                                      _WorkoutTactilePress(
                                        onTap: () => _openExercisePickerSheet(
                                          allExercises: allExercises,
                                          currentSelection: currentSelection,
                                        ),
                                        child: InkWell(
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          onTap: () => _openExercisePickerSheet(
                                            allExercises: allExercises,
                                            currentSelection: currentSelection,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 13,
                                            ),
                                            decoration: BoxDecoration(
                                              color:
                                                  AppColors.secondaryBackground,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: AppColors.primaryAccent,
                                                width: 1.3,
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.fitness_center_rounded,
                                                  color: AppColors.primaryAccent,
                                                  size: 18,
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: AnimatedSwitcher(
                                                    duration: const Duration(
                                                      milliseconds: 200,
                                                    ),
                                                    child: Text(
                                                      '${currentSelection.name} (${currentSelection.equipment})',
                                                      key: ValueKey<String>(
                                                        '${currentSelection.name}-${currentSelection.equipment}',
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        color:
                                                            AppColors.primaryText,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        fontSize: 13.5,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: AppColors
                                                        .primaryAccent
                                                        .withValues(alpha: 0.15),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                  ),
                                                  child: Text(
                                                    '${filtered.length}',
                                                    style: const TextStyle(
                                                      color:
                                                          AppColors.primaryAccent,
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                const Icon(
                                                  Icons.search_rounded,
                                                  size: 18,
                                                  color: AppColors.primaryAccent,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: TextField(
                                              controller: _weightController,
                                              keyboardType:
                                                  const TextInputType
                                                      .numberWithOptions(
                                                decimal: true,
                                              ),
                                              decoration: _inputDecoration(
                                                'Weight (kg)',
                                              ).copyWith(
                                                suffixIcon: IconButton(
                                                  tooltip: '+2.5 kg',
                                                  onPressed: () =>
                                                      _stepWeight(2.5),
                                                  icon: const Icon(
                                                    Icons.add_circle_outline_rounded,
                                                    size: 18,
                                                    color:
                                                        AppColors.primaryAccent,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: TextField(
                                              controller: _repsController,
                                              keyboardType:
                                                  TextInputType.number,
                                              decoration:
                                                  _inputDecoration('Reps')
                                                      .copyWith(
                                                suffixIcon: IconButton(
                                                  tooltip: '+1 rep',
                                                  onPressed: () =>
                                                      _stepReps(1),
                                                  icon: const Icon(
                                                    Icons.add_circle_outline_rounded,
                                                    size: 18,
                                                    color:
                                                        AppColors.primaryAccent,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          _WorkoutTactilePress(
                                            onTap: () => _addSet(filtered),
                                            child: FilledButton.icon(
                                              onPressed: () => _addSet(filtered),
                                              style: FilledButton.styleFrom(
                                                backgroundColor:
                                                    AppColors.secondaryBackground,
                                                foregroundColor:
                                                    AppColors.primaryAccent,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 16,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  side: const BorderSide(
                                                    color:
                                                        AppColors.primaryAccent,
                                                  ),
                                                ),
                                              ),
                                              icon: const Icon(
                                                Icons.add_rounded,
                                                size: 18,
                                              ),
                                              label: const Text('Add'),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  );
                                },
                                loading: () => const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                ),
                                error: (err, _) => Text(
                                  'Failed to load exercises: $err',
                                  style: const TextStyle(color: AppColors.error),
                                ),
                              ),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 240),
                                curve: Curves.easeOutCubic,
                                child: workoutState.activeSets.isEmpty
                                    ? const SizedBox.shrink()
                                    : Column(
                                        children: [
                                          const SizedBox(height: 14),
                                          const Divider(
                                            color: AppColors.cardBorder,
                                          ),
                                          ...workoutState.activeSets
                                              .asMap()
                                              .entries
                                              .map((entry) {
                                            final idx = entry.key;
                                            final s = entry.value;
                                            return TweenAnimationBuilder<double>(
                                              key: ValueKey<String>(
                                                'draft-${s.exercise.id}-${s.setNumber}-${s.weightKg}-${s.reps}',
                                              ),
                                              tween: Tween<double>(
                                                begin: 0.0,
                                                end: 1.0,
                                              ),
                                              duration: const Duration(
                                                milliseconds: 260,
                                              ),
                                              curve: Curves.easeOutCubic,
                                              builder: (context, v, child) {
                                                return Opacity(
                                                  opacity: v,
                                                  child: Transform.translate(
                                                    offset: Offset(
                                                      0,
                                                      (1 - v) * 8,
                                                    ),
                                                    child: child,
                                                  ),
                                                );
                                              },
                                              child: ListTile(
                                                contentPadding: EdgeInsets.zero,
                                                dense: true,
                                                title: Text(
                                                  '${s.exercise.name} • Set ${s.setNumber}',
                                                  style: const TextStyle(
                                                    color: AppColors.primaryText,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                subtitle: Text(
                                                  '${s.weightKg.toStringAsFixed(1)} kg × ${s.reps} reps',
                                                  style: const TextStyle(
                                                    color:
                                                        AppColors.secondaryText,
                                                  ),
                                                ),
                                                trailing: IconButton(
                                                  icon: const Icon(
                                                    Icons.close_rounded,
                                                    size: 18,
                                                    color:
                                                        AppColors.secondaryText,
                                                  ),
                                                  onPressed: () => ref
                                                      .read(
                                                        workoutProvider.notifier,
                                                      )
                                                      .removeDraftSetAt(idx),
                                                ),
                                              ),
                                            );
                                          }),
                                        ],
                                      ),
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
                              _WorkoutTactilePress(
                                onTap: workoutState.isSaving
                                    ? null
                                    : _finishWorkout,
                                child: SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: workoutState.isSaving
                                        ? null
                                        : _finishWorkout,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.primaryAccent,
                                      foregroundColor:
                                          AppColors.onPrimaryAccent,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.check_circle_rounded,
                                    ),
                                    label: Text(
                                      workoutState.isSaving
                                          ? 'Saving Workout...'
                                          : 'Finish & Save Workout',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),
                      _WorkoutStaggerBlock(
                        progress: t,
                        start: 0.16,
                        end: 0.76,
                        child: Text(
                          'Recent Workout History',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(height: 10),

                      if (workoutState.isLoadingHistory)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (workoutState.history.isEmpty)
                        _WorkoutStaggerBlock(
                          progress: t,
                          start: 0.24,
                          end: 0.88,
                          child: const FtCard(
                            child: Text(
                              'No workouts logged yet. Add sets above and save your first session!',
                              style: TextStyle(color: AppColors.secondaryText),
                            ),
                          ),
                        )
                      else
                        ...workoutState.history.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final session = entry.value;
                          final start = (0.24 + idx * 0.08).clamp(0.0, 0.72);
                          final end = (start + 0.36).clamp(start + 0.12, 1.0);

                          return _WorkoutStaggerBlock(
                            key: ValueKey<String>(
                              '${session.id}-$_flowCycle',
                            ),
                            progress: t,
                            start: start,
                            end: end,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _WorkoutTactilePress(
                                onTap: () {},
                                child: FtCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              session.title,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium,
                                            ),
                                          ),
                                          Text(
                                            '${session.durationMinutes} min • ${session.totalVolumeKg.toStringAsFixed(0)} kg',
                                            style: const TextStyle(
                                              color: AppColors.primaryAccent,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Delete Session',
                                            icon: const Icon(
                                              Icons.delete_outline_rounded,
                                              size: 19,
                                              color: AppColors.secondaryText,
                                            ),
                                            onPressed: () => ref
                                                .read(workoutProvider.notifier)
                                                .deleteSession(session.id),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      ...session.sets.map(
                                        (s) => Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 3),
                                          child: Text(
                                            '• ${s.exerciseName} (Set ${s.setNumber}): ${s.weightKg.toStringAsFixed(1)} kg × ${s.reps} reps',
                                            style: const TextStyle(
                                              color: AppColors.secondaryText,
                                              fontSize: 13,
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
                        }),
                    ],
                  );
                },
              ),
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

class _ExercisePickerSheet extends StatefulWidget {
  final List<ExerciseItem> allExercises;
  final ExerciseItem currentSelection;
  final String? selectedExerciseId;
  final String initialMuscleFilter;
  final String initialSearchQuery;
  final List<String> muscleFilters;
  final VoidCallback onTapCustom;
  final void Function(ExerciseItem exercise, String muscle, String query)
      onSelectExercise;

  const _ExercisePickerSheet({
    required this.allExercises,
    required this.currentSelection,
    required this.selectedExerciseId,
    required this.initialMuscleFilter,
    required this.initialSearchQuery,
    required this.muscleFilters,
    required this.onTapCustom,
    required this.onSelectExercise,
  });

  @override
  State<_ExercisePickerSheet> createState() => _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends State<_ExercisePickerSheet> {
  late final TextEditingController _sheetSearchController;
  late String _sheetQuery;
  late String _sheetMuscle;

  @override
  void initState() {
    super.initState();
    _sheetQuery = widget.initialSearchQuery;
    _sheetMuscle = widget.initialMuscleFilter;
    _sheetSearchController = TextEditingController(text: _sheetQuery);
  }

  @override
  void dispose() {
    _sheetSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.allExercises.where((e) {
      final matchesMuscle =
          _sheetMuscle == 'all' || e.muscleGroup == _sheetMuscle;
      final q = _sheetQuery.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          e.name.toLowerCase().contains(q) ||
          e.equipment.toLowerCase().contains(q);
      return matchesMuscle && matchesSearch;
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.50,
      maxChildSize: 0.92,
      expand: false,
      builder: (ctx, scrollController) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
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
                  Expanded(
                    child: Text(
                      'Select Exercise (${filtered.length})',
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      widget.onTapCustom();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor:
                          AppColors.primaryAccent.withValues(alpha: 0.16),
                      foregroundColor: AppColors.primaryAccent,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text(
                      'Custom',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Searchable Pill Input inside Dropdown Sheet
              TextField(
                controller: _sheetSearchController,
                onChanged: (val) => setState(() => _sheetQuery = val),
                decoration: InputDecoration(
                  hintText: 'Search exercise or equipment...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.primaryAccent,
                    size: 20,
                  ),
                  suffixIcon: _sheetQuery.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(
                            Icons.clear_rounded,
                            size: 18,
                          ),
                          onPressed: () {
                            _sheetSearchController.clear();
                            setState(() => _sheetQuery = '');
                          },
                        ),
                  filled: true,
                  fillColor: AppColors.cardBackground,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(
                      color: AppColors.primaryAccent,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Muscle Group Filter Pills inside Sheet
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.muscleFilters.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final filter = widget.muscleFilters[i];
                    final selected = _sheetMuscle == filter;
                    return ChoiceChip(
                      label: Text(
                        filter[0].toUpperCase() + filter.substring(1),
                      ),
                      selected: selected,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _sheetMuscle = filter),
                      selectedColor: AppColors.primaryAccent,
                      backgroundColor: AppColors.cardBackground,
                      labelStyle: TextStyle(
                        color: selected
                            ? AppColors.onPrimaryAccent
                            : AppColors.secondaryText,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      shape: const StadiumBorder(
                        side: BorderSide(color: AppColors.cardBorder),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              // Pill Exercise Options
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'No matching exercises found. Tap "Custom" to add your own.',
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 13,
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final ex = filtered[i];
                          final isSelected = ex == widget.currentSelection ||
                              ex.id == widget.selectedExerciseId;

                          return InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () {
                              widget.onSelectExercise(
                                ex,
                                _sheetMuscle,
                                _sheetQuery,
                              );
                              Navigator.of(ctx).pop();
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primaryAccent
                                        .withValues(alpha: 0.16)
                                    : AppColors.cardBackground,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primaryAccent
                                      : AppColors.cardBorder,
                                  width: isSelected ? 1.4 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${ex.name} (${ex.equipment})',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: isSelected
                                            ? AppColors.primaryAccent
                                            : AppColors.primaryText,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                  if (isSelected)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColors.primaryAccent,
                                      size: 18,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _WorkoutStaggerBlock extends StatelessWidget {
  final double progress;
  final double start;
  final double end;
  final Widget child;

  const _WorkoutStaggerBlock({
    super.key,
    required this.progress,
    required this.start,
    required this.end,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final local = ((progress - start) / (end - start)).clamp(0.0, 1.0);
    return Opacity(
      opacity: local,
      child: Transform.translate(
        offset: Offset(0, (1 - local) * 14),
        child: child,
      ),
    );
  }
}

class _WorkoutTactilePress extends StatefulWidget {
  final VoidCallback? onTap;
  final Widget child;

  const _WorkoutTactilePress({
    required this.onTap,
    required this.child,
  });

  @override
  State<_WorkoutTactilePress> createState() => _WorkoutTactilePressState();
}

class _WorkoutTactilePressState extends State<_WorkoutTactilePress> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || widget.onTap == null) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.982 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}