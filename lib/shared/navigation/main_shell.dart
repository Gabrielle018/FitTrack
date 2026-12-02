import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/nutrition/presentation/nutrition_screen.dart';
import '../../features/profile/presentation/profile_calculator_screen.dart';
import '../../features/workout/presentation/workout_screen.dart';
import '../../features/progress/progress_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  int _transitionKey = 0;
  bool _showLogoTransition = false;
  Timer? _transitionTimer;

  final ValueNotifier<int> _progressRefreshSignal = ValueNotifier<int>(0);
  late final AnimationController _logoController;
  late final Animation<double> _logoScale;

  static const _tabIcons = <IconData>[
    Icons.home_rounded,
    Icons.fitness_center_rounded,
    Icons.restaurant_rounded,
    Icons.show_chart_rounded,
    Icons.person_rounded,
  ];

  static const _tabLabels = <String>[
    'Home',
    'Workout',
    'Nutrition',
    'Progress',
    'Profile',
  ];

  @override
  void initState() {
    super.initState();
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _logoScale = CurvedAnimation(
      parent: _logoController,
      curve: Curves.easeOutBack,
    );
  }

  void _selectTab(int index) {
    final isSameTab = index == _currentIndex;
    _transitionTimer?.cancel();

    setState(() {
      _currentIndex = index;
      _transitionKey++;
      _showLogoTransition = true;
    });

    _logoController.forward(from: 0);

    if (index == 3) {
      _progressRefreshSignal.value++;
    }

    _transitionTimer = Timer(
      Duration(milliseconds: isSameTab ? 180 : 260),
      () {
        if (!mounted) return;
        setState(() => _showLogoTransition = false);
      },
    );
  }

  @override
  void dispose() {
    _transitionTimer?.cancel();
    _logoController.dispose();
    _progressRefreshSignal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      DashboardScreen(
        onNavigateToWorkout: () => _selectTab(1),
        onNavigateToNutrition: () => _selectTab(2),
        onNavigateToProgress: () => _selectTab(3),
      ),
      const WorkoutScreen(),
      const NutritionScreen(),
      ProgressScreen(refreshSignal: _progressRefreshSignal),
      const ProfileCalculatorScreen(),
    ];

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: screens,
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _showLogoTransition ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOut,
                child: Container(
                  color: AppColors.primaryBackground.withValues(alpha: 0.72),
                  child: Center(
                    child: ScaleTransition(
                      scale: _logoScale,
                      child: _TabLogoBadge(
                        key: ValueKey<int>(_transitionKey),
                        icon: _tabIcons[_currentIndex],
                        label: _tabLabels[_currentIndex],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(Icons.fitness_center_rounded),
            label: 'Workout',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_outlined),
            selectedIcon: Icon(Icons.restaurant_rounded),
            label: 'Nutrition',
          ),
          NavigationDestination(
            icon: Icon(Icons.show_chart_outlined),
            selectedIcon: Icon(Icons.show_chart_rounded),
            label: 'Progress',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _TabLogoBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _TabLogoBadge({
    super.key,
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primaryAccent.withValues(alpha: 0.55),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryAccent.withValues(alpha: 0.18),
            blurRadius: 20,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primaryAccent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: AppColors.primaryAccent,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'FITTRACK AI',
                style: TextStyle(
                  color: AppColors.primaryAccent,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}