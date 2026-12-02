import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/ft_card.dart';
import '../../nutrition/providers/nutrition_provider.dart';
import '../../profile/providers/user_metrics_provider.dart';
import '../providers/dashboard_demo_provider.dart';
import '../widgets/ai_coach_banner.dart';
import '../widgets/calorie_summary_card.dart';
import '../widgets/water_tracker_card.dart';
import '../widgets/weekly_activity_chart.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  final VoidCallback onNavigateToWorkout;
  final VoidCallback onNavigateToNutrition;
  final VoidCallback onNavigateToProgress;
  final ValueNotifier<int>? refreshSignal;

  const DashboardScreen({
    super.key,
    required this.onNavigateToWorkout,
    required this.onNavigateToNutrition,
    required this.onNavigateToProgress,
    this.refreshSignal,
  });

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<double> _curve;
  int _flowCycle = 0;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _curve = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );
    widget.refreshSignal?.addListener(_onExternalRefresh);
    _entranceController.forward();
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_onExternalRefresh);
    _entranceController.dispose();
    super.dispose();
  }

  void _onExternalRefresh() {
    _triggerDashboardFlow(reloadCloud: true);
  }

  Future<void> _triggerDashboardFlow({bool reloadCloud = true}) async {
    if (!mounted) return;
    setState(() => _flowCycle++);
    _entranceController.forward(from: 0);

    if (reloadCloud) {
      await ref.read(dashboardDemoProvider.notifier).refreshWeeklyActivity();
    }
  }

  void _showAiCoachPreviewSheet(BuildContext context, DashboardDemoState data) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.secondaryBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final proteinGap =
            (data.proteinTargetG - data.proteinConsumedG).clamp(0, 999);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.primaryAccent,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'FitTrack AI Coach (Module 8 Preview)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Based on today\'s intake (${data.caloriesConsumed}/${data.calorieTarget} kcal, ${data.proteinConsumedG}g/${data.proteinTargetG}g protein):',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              FtCard(
                backgroundColor: AppColors.cardBackground,
                child: Text(
                  '• Nutrition check: You have ${data.remainingCalories} kcal and ${proteinGap}g protein remaining. A lean protein meal (e.g., chicken breast or eggs with steamed rice) fits cleanly within your daily target.\n'
                  '• Training check: ${data.todayWorkoutTitle} is halfway logged (${data.completedExercises}/${data.totalExercises} exercises).',
                  style: const TextStyle(
                    color: AppColors.primaryText,
                    height: 1.45,
                    fontSize: 13.5,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Note: Live OpenAI + Supabase Edge Function coaching will be connected in Phase 9.',
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final demoData = ref.watch(dashboardDemoProvider);
    final metrics = ref.watch(userMetricsProvider);
    final nutrition = ref.watch(nutritionProvider);
    final nutritionNotifier = ref.read(nutritionProvider.notifier);

    final isLiveSynced = nutrition.foodLogs.isNotEmpty ||
        nutrition.waterLogs.isNotEmpty ||
        metrics.lastSyncedLabel != null;

    final resolvedName =
        metrics.displayName.isNotEmpty && metrics.displayName != 'Athlete'
            ? metrics.displayName
            : demoData.userName;

    final liveData = demoData.copyWith(
      userName: resolvedName,
      currentWeightKg: metrics.input.weightKg,
      calorieTarget: metrics.result.recommendedCalories,
      proteinTargetG: metrics.result.macros.proteinGrams,
      carbsTargetG: metrics.result.macros.carbsGrams,
      fatTargetG: metrics.result.macros.fatGrams,
      caloriesConsumed: nutrition.totalCalories.round(),
      proteinConsumedG: nutrition.totalProteinG.round(),
      carbsConsumedG: nutrition.totalCarbsG.round(),
      fatConsumedG: nutrition.totalFatG.round(),
      waterConsumedMl: nutrition.totalWaterMl,
    );

    final statusColor =
        isLiveSynced ? AppColors.primaryAccent : AppColors.warning;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: RefreshIndicator(
              color: AppColors.primaryAccent,
              onRefresh: () => _triggerDashboardFlow(reloadCloud: true),
              child: AnimatedBuilder(
                animation: _curve,
                builder: (context, _) {
                  final t = _curve.value;
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [
                      // 1. Top Header + Animated Live/Demo Badge + Refresh Flow
                      _DashboardStaggerBlock(
                        progress: t,
                        start: 0.0,
                        end: 0.42,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Welcome back, ${liveData.userName}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Today\'s fitness overview',
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 260),
                                  curve: Curves.easeOut,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: statusColor.withValues(alpha: 0.4),
                                    ),
                                  ),
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 220),
                                    transitionBuilder: (child, anim) =>
                                        FadeTransition(
                                      opacity: anim,
                                      child: ScaleTransition(
                                        scale:
                                            Tween<double>(begin: 0.92, end: 1.0)
                                                .animate(anim),
                                        child: child,
                                      ),
                                    ),
                                    child: Text(
                                      isLiveSynced ? 'Live Sync' : 'Demo Data',
                                      key: ValueKey<bool>(isLiveSynced),
                                      style: TextStyle(
                                        color: statusColor,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  tooltip: 'Refresh dashboard',
                                  onPressed: () =>
                                      _triggerDashboardFlow(reloadCloud: true),
                                  icon: const Icon(
                                    Icons.refresh_rounded,
                                    size: 20,
                                    color: AppColors.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // 2. Quick Status Strip (Weight & Workout Progress)
                      _DashboardStaggerBlock(
                        progress: t,
                        start: 0.10,
                        end: 0.54,
                        child: Row(
                          children: [
                            Expanded(
                              child: _TactileCard(
                                onTap: widget.onNavigateToProgress,
                                child: FtCard(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Current Weight',
                                        style: TextStyle(
                                          color: AppColors.secondaryText,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          AnimatedSwitcher(
                                            duration: const Duration(
                                                milliseconds: 260),
                                            transitionBuilder: (child, anim) =>
                                                FadeTransition(
                                              opacity: anim,
                                              child: SlideTransition(
                                                position: Tween<Offset>(
                                                  begin: const Offset(0, 0.25),
                                                  end: Offset.zero,
                                                ).animate(anim),
                                                child: child,
                                              ),
                                            ),
                                            child: Text(
                                              liveData.currentWeightKg
                                                  .toStringAsFixed(1),
                                              key: ValueKey<String>(
                                                '${liveData.currentWeightKg.toStringAsFixed(1)}-$_flowCycle',
                                              ),
                                              style: const TextStyle(
                                                color: AppColors.primaryText,
                                                fontSize: 22,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          const Text(
                                            'kg',
                                            style: TextStyle(
                                              color: AppColors.secondaryText,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _TactileCard(
                                onTap: widget.onNavigateToWorkout,
                                child: FtCard(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Today\'s Session',
                                        style: TextStyle(
                                          color: AppColors.secondaryText,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(
                                            '${liveData.completedExercises}/${liveData.totalExercises}',
                                            style: const TextStyle(
                                              color: AppColors.primaryAccent,
                                              fontSize: 22,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          const Text(
                                            'exercises',
                                            style: TextStyle(
                                              color: AppColors.secondaryText,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 3. AI Coach Entry Point
                      _DashboardStaggerBlock(
                        progress: t,
                        start: 0.20,
                        end: 0.66,
                        child: _TactileCard(
                          onTap: () =>
                              _showAiCoachPreviewSheet(context, liveData),
                          child: AiCoachBanner(
                            onOpenCoach: () =>
                                _showAiCoachPreviewSheet(context, liveData),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 4. Calorie & Macronutrient Card (Live Nutrition + Profile Targets)
                      _DashboardStaggerBlock(
                        progress: t,
                        start: 0.30,
                        end: 0.78,
                        child: _TactileCard(
                          onTap: widget.onNavigateToNutrition,
                          child: CalorieSummaryCard(
                            key: ValueKey<int>(_flowCycle),
                            data: liveData,
                            flowCycle: _flowCycle,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 5. Today's Workout Card
                      _DashboardStaggerBlock(
                        progress: t,
                        start: 0.40,
                        end: 0.88,
                        child: _TactileCard(
                          onTap: widget.onNavigateToWorkout,
                          child: FtCard(
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.secondaryBackground,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.fitness_center_rounded,
                                    color: AppColors.primaryAccent,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        liveData.todayWorkoutTitle,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        liveData.todayWorkoutFocus,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 16,
                                  color: AppColors.secondaryText,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 6. Interactive Water Tracker (Synced with Supabase water_logs)
                      _DashboardStaggerBlock(
                        progress: t,
                        start: 0.50,
                        end: 0.94,
                        child: WaterTrackerCard(
                          key: ValueKey<int>(_flowCycle),
                          consumedMl: nutrition.totalWaterMl,
                          targetMl: liveData.waterTargetMl,
                          onAddCup: () => nutritionNotifier.logWater(250),
                          onRemoveCup: () =>
                              nutritionNotifier.removeLatestWaterLog(),
                          flowCycle: _flowCycle,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 7. Weekly Consistency Chart
                      _DashboardStaggerBlock(
                        progress: t,
                        start: 0.58,
                        end: 1.0,
                        child: WeeklyActivityChart(
                          key: ValueKey<int>(_flowCycle),
                          days: liveData.weeklyActivity,
                        ),
                      ),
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
}

class _DashboardStaggerBlock extends StatelessWidget {
  final double progress;
  final double start;
  final double end;
  final Widget child;

  const _DashboardStaggerBlock({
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

class _TactileCard extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;

  const _TactileCard({
    required this.onTap,
    required this.child,
  });

  @override
  State<_TactileCard> createState() => _TactileCardState();
}

class _TactileCardState extends State<_TactileCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) {
        _setPressed(false);
        widget.onTap();
      },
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