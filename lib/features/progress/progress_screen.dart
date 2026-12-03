import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../shared/widgets/ft_card.dart';
import '../profile/providers/user_metrics_provider.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  final ValueNotifier<int>? refreshSignal;

  const ProgressScreen({super.key, this.refreshSignal});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen>
    with SingleTickerProviderStateMixin {
  final _client = Supabase.instance.client;
  late final AnimationController _animController;
  late final Animation<double> _curve;

  bool _loading = true;
  bool _hasLoadedOnce = false;
  String? _error;

  double _currentWeightKg = 0;
  double _targetWeightKg = 0;
  double _targetCalories = 2100;
  double _targetProteinG = 140;

  int _sessionsCount = 0;
  int _selectedDayIndex = 6;
  int _selectedWeightIndex = 0;

  List<_WeightEntry> _weightHistory = const [];
  List<_DailyMetric> _last7Days = const [];
  List<_LiftRecord> _topLifts = const [];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _curve = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );
    widget.refreshSignal?.addListener(_onExternalRefresh);
    _loadProgress();
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_onExternalRefresh);
    _animController.dispose();
    super.dispose();
  }

  void _onExternalRefresh() {
    if (!_hasLoadedOnce || _loading) return;
    _loadProgress(silent: true);
  }

  Future<void> _loadProgress({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    } else {
      _error = null;
    }

    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        setState(() {
          _loading = false;
          _error = 'Sign in to view your progress analytics.';
        });
        return;
      }

      DateTime? profileUpdatedAt;

      // 1. Profile & Goals
      try {
        final profile = await _client
            .from('profiles')
            .select()
            .eq('id', userId)
            .maybeSingle();
        final w = profile?['weight_kg'] ?? profile?['current_weight_kg'];
        final tw = profile?['target_weight_kg'] ?? profile?['goal_weight_kg'];
        final tc = profile?['target_calories'] ?? profile?['daily_calories'];
        final tp = profile?['target_protein_g'] ?? profile?['daily_protein_g'];

        if (w is num) _currentWeightKg = w.toDouble();
        if (tw is num) _targetWeightKg = tw.toDouble();
        if (tc is num && tc > 0) _targetCalories = tc.toDouble();
        if (tp is num && tp > 0) _targetProteinG = tp.toDouble();

        final rawUpdated = profile?['updated_at'] ?? profile?['created_at'];
        if (rawUpdated != null) {
          profileUpdatedAt = DateTime.tryParse(rawUpdated.toString());
        }
      } catch (_) {}

      try {
        final goalRow = await _client
            .from('user_goals')
            .select()
            .eq('user_id', userId)
            .maybeSingle();
        if (goalRow != null) {
          final tw = goalRow['target_weight_kg'] ?? goalRow['goal_weight_kg'];
          final tc = goalRow['target_calories'] ?? goalRow['calories_target'];
          final tp = goalRow['target_protein_g'] ?? goalRow['protein_target'];
          if (tw is num && tw > 0) _targetWeightKg = tw.toDouble();
          if (tc is num && tc > 0) _targetCalories = tc.toDouble();
          if (tp is num && tp > 0) _targetProteinG = tp.toDouble();
        }
      } catch (_) {}

      // 2. Bodyweight history
      final loadedWeights = <_WeightEntry>[];
      try {
        final rows = await _client
            .from('weight_logs')
            .select('weight_kg, logged_date, created_at')
            .eq('user_id', userId)
            .order('logged_date', ascending: true)
            .limit(14);

        for (final r in (rows as List)) {
          final w = r['weight_kg'];
          if (w is num && w > 0) {
            final rawDate =
                (r['logged_date'] ?? r['created_at'] ?? '').toString();
            final dt = DateTime.tryParse(rawDate) ?? DateTime.now();
            loadedWeights.add(
              _WeightEntry(
                date: dt,
                label: '${dt.month}/${dt.day}',
                weightKg: w.toDouble(),
              ),
            );
          }
        }
      } catch (e) {
        debugPrint('weight_logs fetch failed: $e');
      }

      if (loadedWeights.isEmpty && _currentWeightKg > 0) {
        final dt = profileUpdatedAt ?? DateTime.now();
        loadedWeights.add(
          _WeightEntry(
            date: dt,
            label: '${dt.month}/${dt.day}',
            weightKg: _currentWeightKg,
          ),
        );
      } else if (loadedWeights.isNotEmpty) {
        _currentWeightKg = loadedWeights.last.weightKg;
      }

      // 3. Build 7-day date buckets
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final dayKeys = List.generate(7, (i) {
        final d = today.subtract(Duration(days: 6 - i));
        return _isoDate(d);
      });

      final calMap = <String, double>{for (final k in dayKeys) k: 0};
      final proMap = <String, double>{for (final k in dayKeys) k: 0};
      final waterMap = <String, int>{for (final k in dayKeys) k: 0};

      try {
        final foodRows = await _client
            .from('food_logs')
            .select()
            .eq('user_id', userId)
            .gte('logged_date', dayKeys.first);

        for (final r in (foodRows as List)) {
          final rawDate =
              (r['logged_date'] ?? r['created_at'] ?? '').toString();
          final dateKey = rawDate.split('T').first;
          if (!calMap.containsKey(dateKey)) continue;

          final c = r['calories'];
          final p = r['protein_g'] ?? r['protein'];
          if (c is num) calMap[dateKey] = (calMap[dateKey] ?? 0) + c.toDouble();
          if (p is num) proMap[dateKey] = (proMap[dateKey] ?? 0) + p.toDouble();
        }
      } catch (_) {}

      try {
        final waterRows = await _client
            .from('water_logs')
            .select('amount_ml, logged_date')
            .eq('user_id', userId)
            .gte('logged_date', dayKeys.first);

        for (final r in (waterRows as List)) {
          final dateKey = (r['logged_date'] ?? '').toString().split('T').first;
          if (!waterMap.containsKey(dateKey)) continue;
          final amt = r['amount_ml'];
          if (amt is num) {
            waterMap[dateKey] = (waterMap[dateKey] ?? 0) + amt.toInt();
          }
        }
      } catch (_) {}

      final metrics = List.generate(7, (i) {
        final d = today.subtract(Duration(days: 6 - i));
        final key = dayKeys[i];
        return _DailyMetric(
          date: d,
          label: _shortWeekday(d.weekday),
          calories: calMap[key] ?? 0,
          proteinG: proMap[key] ?? 0,
          waterMl: waterMap[key] ?? 0,
        );
      });

      // 4. Workout sessions & sets
      try {
        final sessions = await _client
            .from('workout_sessions')
            .select()
            .eq('user_id', userId);
        _sessionsCount = (sessions as List).length;
      } catch (_) {}

      try {
        final setsRows = await _client.from('workout_sets').select();
        final bestMap = <String, _LiftRecord>{};

        for (final r in (setsRows as List)) {
          final name =
              (r['exercise_name'] ?? r['exercise'] ?? 'Exercise').toString();
          final wRaw = r['weight_kg'] ?? r['weight'];
          final repsRaw = r['reps'];
          if (wRaw is num && wRaw > 0) {
            final weight = wRaw.toDouble();
            final reps = repsRaw is num ? repsRaw.toInt() : 1;
            final est1Rm = weight * (1 + reps / 30.0);
            final existing = bestMap[name];
            if (existing == null || est1Rm > existing.estimated1Rm) {
              bestMap[name] = _LiftRecord(
                name: name,
                bestWeightKg: weight,
                reps: reps,
                estimated1Rm: est1Rm,
              );
            }
          }
        }

        final sorted = bestMap.values.toList()
          ..sort((a, b) => b.estimated1Rm.compareTo(a.estimated1Rm));
        _topLifts = sorted.take(5).toList();
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _weightHistory = loadedWeights;
        _selectedWeightIndex =
            loadedWeights.isNotEmpty ? loadedWeights.length - 1 : 0;
        _last7Days = metrics;
        _selectedDayIndex = 6;
        _loading = false;
      });
      _hasLoadedOnce = true;
      _animController.forward(from: 0);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openLogWeightSheet() async {
    final controller = TextEditingController(
      text: _currentWeightKg > 0 ? _currentWeightKg.toStringAsFixed(1) : '',
    );
    String? sheetError;
    bool saving = false;

    final savedWeight = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.secondaryBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> submit() async {
              final val = double.tryParse(controller.text.trim());
              if (val == null || val < 25 || val > 350) {
                setSheetState(() {
                  sheetError = 'Enter a valid bodyweight in kg (25 - 350).';
                });
                return;
              }

              setSheetState(() {
                saving = true;
                sheetError = null;
              });

              final userId = _client.auth.currentUser?.id;
              if (userId == null) {
                setSheetState(() {
                  saving = false;
                  sheetError = 'You must be signed in to log weight.';
                });
                return;
              }

              final todayStr = _isoDate(DateTime.now());

              try {
                await _client.from('weight_logs').insert({
                  'user_id': userId,
                  'weight_kg': val,
                  'logged_date': todayStr,
                });
              } catch (e) {
                debugPrint('weight_logs insert failed: $e');
                if (ctx.mounted) {
                  setSheetState(() {
                    saving = false;
                    sheetError = 'Failed to save weight log: $e';
                  });
                }
                return;
              }

              // Optional profile sync if weight_kg column exists
              try {
                await _client
                    .from('profiles')
                    .update({'weight_kg': val}).eq('id', userId);
              } catch (e) {
                debugPrint('Optional profiles weight_kg sync skipped: $e');
              }

              if (!ctx.mounted) return;
              Navigator.of(ctx).pop(val);
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Log Today\'s Bodyweight',
                        style: TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Weigh yourself in the morning before eating for the most consistent trend line.',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Bodyweight (kg)',
                      suffixText: 'kg',
                      filled: true,
                      fillColor: AppColors.cardBackground,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColors.cardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColors.cardBorder),
                      ),
                    ),
                  ),
                  if (sheetError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      sheetError!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: saving ? null : submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryAccent,
                        foregroundColor: AppColors.onPrimaryAccent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.monitor_weight_outlined),
                      label: Text(
                        saving ? 'Saving...' : 'Save Weight Entry',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    controller.dispose();

    if (savedWeight == null || !mounted) return;

    ref.read(userMetricsProvider.notifier).updateWeightOnly(savedWeight);
    await _loadProgress(silent: true);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Logged bodyweight: ${savedWeight.toStringAsFixed(1)} kg'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _isoDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  String _shortWeekday(int weekday) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[(weekday - 1).clamp(0, 6)];
  }

  @override
  Widget build(BuildContext context) {
    final activeDays = _last7Days.where((d) => d.calories > 0).length;
    final avgProtein = _last7Days.isEmpty
        ? 0.0
        : _last7Days.fold<double>(0, (s, e) => s + e.proteinG) / 7.0;
    final proteinAdherence =
        (_targetProteinG > 0 ? avgProtein / _targetProteinG : 0.0)
            .clamp(0.0, 1.0);

    final selectedMetric = _last7Days.isNotEmpty
        ? _last7Days[_selectedDayIndex.clamp(0, _last7Days.length - 1)]
        : null;

    final selectedWeight = _weightHistory.isNotEmpty
        ? _weightHistory[_selectedWeightIndex.clamp(0, _weightHistory.length - 1)]
        : null;

    final weightDelta = _weightHistory.length >= 2
        ? _weightHistory.last.weightKg - _weightHistory.first.weightKg
        : 0.0;

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      appBar: AppBar(
        backgroundColor: AppColors.primaryBackground,
        elevation: 0,
        title: const Text(
          'Progress',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton.icon(
            onPressed: _openLogWeightSheet,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryAccent,
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text(
              'Log Weight',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            tooltip: 'Refresh analytics',
            onPressed: () => _loadProgress(silent: false),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primaryAccent),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: AppColors.error),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : RefreshIndicator(
                  color: AppColors.primaryAccent,
                  onRefresh: () => _loadProgress(silent: true),
                  child: AnimatedBuilder(
                    animation: _curve,
                    builder: (context, _) {
                      final t = _curve.value;
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          // 1. Animated Bodyweight Trend Line Chart
                          _StaggerItem(
                            progress: t,
                            start: 0.0,
                            end: 0.55,
                            child: FtCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'BODYWEIGHT TREND',
                                              style: TextStyle(
                                                color: AppColors.primaryAccent,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 1.0,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.baseline,
                                              textBaseline:
                                                  TextBaseline.alphabetic,
                                              children: [
                                                Text(
                                                  _currentWeightKg > 0
                                                      ? '${_currentWeightKg.toStringAsFixed(1)} kg'
                                                      : '--',
                                                  style: const TextStyle(
                                                    color:
                                                        AppColors.primaryText,
                                                    fontSize: 22,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                if (_weightHistory.length >= 2)
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: AppColors
                                                          .primaryAccent
                                                          .withValues(
                                                              alpha: 0.14),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              999),
                                                    ),
                                                    child: Text(
                                                      '${weightDelta >= 0 ? '+' : ''}${weightDelta.toStringAsFixed(1)} kg',
                                                      style: const TextStyle(
                                                        color: AppColors
                                                            .primaryAccent,
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      FilledButton.tonalIcon(
                                        onPressed: _openLogWeightSheet,
                                        style: FilledButton.styleFrom(
                                          backgroundColor: AppColors
                                              .primaryAccent
                                              .withValues(alpha: 0.15),
                                          foregroundColor:
                                              AppColors.primaryAccent,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                        ),
                                        icon: const Icon(
                                          Icons.monitor_weight_outlined,
                                          size: 16,
                                        ),
                                        label: const Text(
                                          'Log',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    selectedWeight != null
                                        ? 'Selected (${selectedWeight.label}): ${selectedWeight.weightKg.toStringAsFixed(1)} kg${_targetWeightKg > 0 ? ' • Goal ${_targetWeightKg.toStringAsFixed(1)} kg' : ''}'
                                        : 'Tap Log to record your first weigh-in',
                                    style: const TextStyle(
                                      color: AppColors.secondaryText,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    height: 150,
                                    child: _weightHistory.isEmpty
                                        ? const Center(
                                            child: Text(
                                              'No bodyweight entries logged yet.',
                                              style: TextStyle(
                                                color: AppColors.secondaryText,
                                                fontSize: 13,
                                              ),
                                            ),
                                          )
                                        : _AnimatedWeightLineChart(
                                            entries: _weightHistory,
                                            targetWeightKg: _targetWeightKg,
                                            selectedIndex: _selectedWeightIndex,
                                            animProgress: t,
                                            onSelectPoint: (idx) {
                                              setState(() =>
                                                  _selectedWeightIndex = idx);
                                            },
                                          ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // 2. Hero Consistency Ring + KPI Strip
                          _StaggerItem(
                            progress: t,
                            start: 0.12,
                            end: 0.68,
                            child: FtCard(
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 88,
                                    height: 88,
                                    child: CustomPaint(
                                      painter: _RadialRingPainter(
                                        progress: proteinAdherence * t,
                                        accentColor: AppColors.primaryAccent,
                                        trackColor: AppColors.cardBorder,
                                      ),
                                      child: Center(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              '${(proteinAdherence * 100 * t).round()}%',
                                              style: const TextStyle(
                                                color: AppColors.primaryText,
                                                fontSize: 17,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const Text(
                                              'Protein',
                                              style: TextStyle(
                                                color: AppColors.secondaryText,
                                                fontSize: 10,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          '7-DAY CONSISTENCY',
                                          style: TextStyle(
                                            color: AppColors.primaryAccent,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 1.0,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '$activeDays / 7 Days • $_sessionsCount Workouts',
                                          style: const TextStyle(
                                            color: AppColors.primaryText,
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Avg ${avgProtein.toStringAsFixed(0)}g / ${_targetProteinG.toStringAsFixed(0)}g protein • ${(_last7Days.fold<int>(0, (s, e) => s + e.waterMl) / 1000).toStringAsFixed(1)}L water',
                                          style: const TextStyle(
                                            color: AppColors.secondaryText,
                                            fontSize: 12,
                                            height: 1.35,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // 3. Interactive 7-Day Calorie Bar Graph
                          _StaggerItem(
                            progress: t,
                            start: 0.24,
                            end: 0.84,
                            child: FtCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Expanded(
                                        child: Text(
                                          'Calorie Intake',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: AppColors.primaryText,
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (selectedMetric != null) ...[
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryAccent
                                                  .withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              '${selectedMetric.label}: ${selectedMetric.calories.toStringAsFixed(0)} kcal • ${selectedMetric.proteinG.toStringAsFixed(0)}g P',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: AppColors.primaryAccent,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Tap any day bar to inspect macros • Target ${_targetCalories.toStringAsFixed(0)} kcal',
                                    style: const TextStyle(
                                      color: AppColors.secondaryText,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  SizedBox(
                                    height: 162,
                                    child: _InteractiveCalorieChart(
                                      days: _last7Days,
                                      targetCalories: _targetCalories,
                                      selectedIndex: _selectedDayIndex,
                                      animProgress: t,
                                      onSelectDay: (idx) {
                                        setState(() => _selectedDayIndex = idx);
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // 4. Strength PRs & Est. 1RM
                          _StaggerItem(
                            progress: t,
                            start: 0.36,
                            end: 1.0,
                            child: FtCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Strength PRs & Est. 1RM',
                                        style: TextStyle(
                                          color: AppColors.primaryText,
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        'Top Lifts',
                                        style: TextStyle(
                                          color: AppColors.secondaryText,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  if (_topLifts.isEmpty)
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 12),
                                      child: Text(
                                        'Log sets in your Workout tab to unlock strength progression bars.',
                                        style: TextStyle(
                                          color: AppColors.secondaryText,
                                          fontSize: 13,
                                        ),
                                      ),
                                    )
                                  else
                                    ..._topLifts.map((lift) {
                                      final max1Rm = _topLifts.first.estimated1Rm;
                                      final ratio = max1Rm > 0
                                          ? (lift.estimated1Rm / max1Rm)
                                              .clamp(0.15, 1.0)
                                          : 0.0;

                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 14),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    lift.name,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color:
                                                          AppColors.primaryText,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontSize: 13.5,
                                                    ),
                                                  ),
                                                ),
                                                Text(
                                                  '${lift.bestWeightKg.toStringAsFixed(1)} kg × ${lift.reps}  (1RM ~${lift.estimated1Rm.toStringAsFixed(0)} kg)',
                                                  style: const TextStyle(
                                                    color:
                                                        AppColors.primaryAccent,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              child: Container(
                                                height: 8,
                                                width: double.infinity,
                                                color: AppColors.cardBorder,
                                                child: FractionallySizedBox(
                                                  alignment:
                                                      Alignment.centerLeft,
                                                  widthFactor: ratio * t,
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                      color: AppColors
                                                          .primaryAccent,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              999),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
    );
  }
}

class _WeightEntry {
  final DateTime date;
  final String label;
  final double weightKg;

  const _WeightEntry({
    required this.date,
    required this.label,
    required this.weightKg,
  });
}

class _DailyMetric {
  final DateTime date;
  final String label;
  final double calories;
  final double proteinG;
  final int waterMl;

  const _DailyMetric({
    required this.date,
    required this.label,
    required this.calories,
    required this.proteinG,
    required this.waterMl,
  });
}

class _LiftRecord {
  final String name;
  final double bestWeightKg;
  final int reps;
  final double estimated1Rm;

  const _LiftRecord({
    required this.name,
    required this.bestWeightKg,
    required this.reps,
    required this.estimated1Rm,
  });
}

class _AnimatedWeightLineChart extends StatelessWidget {
  final List<_WeightEntry> entries;
  final double targetWeightKg;
  final int selectedIndex;
  final double animProgress;
  final ValueChanged<int> onSelectPoint;

  const _AnimatedWeightLineChart({
    required this.entries,
    required this.targetWeightKg,
    required this.selectedIndex,
    required this.animProgress,
    required this.onSelectPoint,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) {
            if (entries.length <= 1) return;
            final dx = details.localPosition.dx;
            final step = constraints.maxWidth / (entries.length - 1);
            final idx = (dx / step).round().clamp(0, entries.length - 1);
            onSelectPoint(idx);
          },
          child: CustomPaint(
            size: Size(constraints.maxWidth, constraints.maxHeight),
            painter: _WeightTrendPainter(
              entries: entries,
              targetWeightKg: targetWeightKg,
              selectedIndex: selectedIndex,
              animProgress: animProgress,
              accentColor: AppColors.primaryAccent,
              gridColor: AppColors.cardBorder,
              labelColor: AppColors.secondaryText,
            ),
          ),
        );
      },
    );
  }
}

class _WeightTrendPainter extends CustomPainter {
  final List<_WeightEntry> entries;
  final double targetWeightKg;
  final int selectedIndex;
  final double animProgress;
  final Color accentColor;
  final Color gridColor;
  final Color labelColor;

  _WeightTrendPainter({
    required this.entries,
    required this.targetWeightKg,
    required this.selectedIndex,
    required this.animProgress,
    required this.accentColor,
    required this.gridColor,
    required this.labelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (entries.isEmpty) return;

    const topPad = 14.0;
    const bottomPad = 24.0;
    const sidePad = 14.0;
    final chartHeight = size.height - topPad - bottomPad;
    final chartWidth = size.width - sidePad * 2;

    final values = entries.map((e) => e.weightKg).toList();
    if (targetWeightKg > 0) values.add(targetWeightKg);

    final minVal = values.reduce(math.min) - 1.2;
    final maxVal = values.reduce(math.max) + 1.2;
    final span = (maxVal - minVal) <= 0 ? 1.0 : (maxVal - minVal);

    double yFor(double w) {
      final norm = ((w - minVal) / span).clamp(0.0, 1.0);
      return topPad + chartHeight * (1 - norm);
    }

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    for (int i = 0; i < 3; i++) {
      final y = topPad + (chartHeight / 2) * i;
      canvas.drawLine(
        Offset(sidePad, y),
        Offset(size.width - sidePad, y),
        gridPaint,
      );
    }

    if (targetWeightKg > 0) {
      final ty = yFor(targetWeightKg);
      final targetPaint = Paint()
        ..color = labelColor.withValues(alpha: 0.5)
        ..strokeWidth = 1.2;
      double sx = sidePad;
      while (sx < size.width - sidePad) {
        canvas.drawLine(
          Offset(sx, ty),
          Offset(math.min(sx + 5, size.width - sidePad), ty),
          targetPaint,
        );
        sx += 9;
      }
    }

    final points = List<Offset>.generate(entries.length, (i) {
      final x = entries.length == 1
          ? size.width / 2
          : sidePad + (chartWidth * i / (entries.length - 1));
      return Offset(x, yFor(entries[i].weightKg));
    });

    if (points.length >= 2) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 0; i < points.length - 1; i++) {
        final p0 = points[i];
        final p1 = points[i + 1];
        final midX = (p0.dx + p1.dx) / 2;
        path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }

      final metrics = path.computeMetrics().toList();
      if (metrics.isNotEmpty) {
        final metric = metrics.first;
        final drawnPath =
            metric.extractPath(0, metric.length * animProgress.clamp(0.0, 1.0));

        final fillPath = Path.from(drawnPath);
        final lastTangent = metric
            .getTangentForOffset(metric.length * animProgress.clamp(0.0, 1.0));
        final endX = lastTangent?.position.dx ?? points.last.dx;
        fillPath.lineTo(endX, topPad + chartHeight);
        fillPath.lineTo(points.first.dx, topPad + chartHeight);
        fillPath.close();

        final fillPaint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              accentColor.withValues(alpha: 0.28 * animProgress),
              accentColor.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTWH(0, topPad, size.width, chartHeight));

        canvas.drawPath(fillPath, fillPaint);

        final linePaint = Paint()
          ..color = accentColor
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2.8;
        canvas.drawPath(drawnPath, linePaint);
      }
    }

    for (int i = 0; i < points.length; i++) {
      final threshold =
          points.length == 1 ? 0.0 : (i / (points.length - 1)) * 0.9;
      if (animProgress < threshold) continue;

      final pt = points[i];
      final isSelected = i == selectedIndex;

      if (isSelected) {
        canvas.drawCircle(
          pt,
          9,
          Paint()..color = accentColor.withValues(alpha: 0.22),
        );
      }
      canvas.drawCircle(
        pt,
        isSelected ? 4.5 : 3.2,
        Paint()..color = accentColor,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: entries[i].label,
          style: TextStyle(
            color: isSelected ? accentColor : labelColor,
            fontSize: 10.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pt.dx - tp.width / 2, size.height - 16));
    }
  }

  @override
  bool shouldRepaint(covariant _WeightTrendPainter oldDelegate) =>
      oldDelegate.animProgress != animProgress ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.entries != entries;
}

class _StaggerItem extends StatelessWidget {
  final double progress;
  final double start;
  final double end;
  final Widget child;

  const _StaggerItem({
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
        offset: Offset(0, (1 - local) * 16),
        child: child,
      ),
    );
  }
}

class _RadialRingPainter extends CustomPainter {
  final double progress;
  final Color accentColor;
  final Color trackColor;

  _RadialRingPainter({
    required this.progress,
    required this.accentColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 9.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final progressPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);
    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RadialRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _InteractiveCalorieChart extends StatelessWidget {
  final List<_DailyMetric> days;
  final double targetCalories;
  final int selectedIndex;
  final double animProgress;
  final ValueChanged<int> onSelectDay;

  const _InteractiveCalorieChart({
    required this.days,
    required this.targetCalories,
    required this.selectedIndex,
    required this.animProgress,
    required this.onSelectDay,
  });

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) return const SizedBox.shrink();

    final maxLogged = days.fold<double>(
      targetCalories * 1.15,
      (prev, d) => d.calories > prev ? d.calories * 1.1 : prev,
    );
    final ceiling = maxLogged <= 0 ? 2500.0 : maxLogged;
    final targetRatio = (targetCalories / ceiling).clamp(0.1, 0.92);

    return Stack(
      children: [
        Positioned.fill(
          bottom: 24,
          child: CustomPaint(
            painter: _TargetLinePainter(
              ratio: targetRatio,
              lineColor: AppColors.secondaryText.withValues(alpha: 0.4),
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(days.length, (i) {
            final item = days[i];
            final isSelected = i == selectedIndex;
            final fillRatio =
                ((item.calories / ceiling) * animProgress).clamp(0.03, 1.0);

            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelectDay(i),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: fillRatio,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: isSelected ? 24 : 18,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryAccent
                                  : AppColors.primaryAccent
                                      .withValues(alpha: 0.35),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.label,
                      style: TextStyle(
                        color: isSelected
                            ? AppColors.primaryAccent
                            : AppColors.secondaryText,
                        fontSize: 11.5,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _TargetLinePainter extends CustomPainter {
  final double ratio;
  final Color lineColor;

  _TargetLinePainter({required this.ratio, required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * (1 - ratio);
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.2;

    const dashWidth = 5.0;
    const dashSpace = 4.0;
    double startX = 0;
    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, y),
        Offset(math.min(startX + dashWidth, size.width), y),
        paint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _TargetLinePainter oldDelegate) =>
      oldDelegate.ratio != ratio;
}