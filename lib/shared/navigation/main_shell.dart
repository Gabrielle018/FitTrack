import 'dart:async';
import 'package:flutter/material.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/nutrition/presentation/nutrition_screen.dart';
import '../../features/profile/presentation/profile_calculator_screen.dart';
import '../../features/workout/presentation/workout_screen.dart';
import '../../features/progress/progress_screen.dart';
import '../widgets/tab_switch_transition.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  int _transitionKey = 0;
  bool _showLogoTransition = false;
  Timer? _transitionTimer;

  final ValueNotifier<int> _dashboardRefreshSignal = ValueNotifier<int>(0);
  final ValueNotifier<int> _progressRefreshSignal = ValueNotifier<int>(0);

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

  void _selectTab(int index) {
    final isSameTab = index == _currentIndex;
    _transitionTimer?.cancel();

    setState(() {
      _currentIndex = index;
      _transitionKey++;
      _showLogoTransition = true;
    });

    if (index == 0) {
      _dashboardRefreshSignal.value++;
    } else if (index == 3) {
      _progressRefreshSignal.value++;
    }

    _transitionTimer = Timer(
      Duration(milliseconds: isSameTab ? 180 : 280),
      () {
        if (!mounted) return;
        setState(() => _showLogoTransition = false);
      },
    );
  }

  @override
  void dispose() {
    _transitionTimer?.cancel();
    _dashboardRefreshSignal.dispose();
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
        refreshSignal: _dashboardRefreshSignal,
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
          TabSwitchTransition(
            activeIndex: _currentIndex,
            triggerCount: _transitionKey,
            visible: _showLogoTransition,
            icon: _tabIcons[_currentIndex],
            label: _tabLabels[_currentIndex],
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