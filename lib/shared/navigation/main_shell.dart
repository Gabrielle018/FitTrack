import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/placeholders/placeholder_tab_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      DashboardScreen(
        onNavigateToWorkout: () => _selectTab(1),
        onNavigateToNutrition: () => _selectTab(2),
        onNavigateToProgress: () => _selectTab(3),
      ),
      const PlaceholderTabScreen(
        title: 'Workout',
        moduleLabel: 'PHASE 6 • MODULE 4',
        description:
            'Exercise library, split routines, live set/rep logging, rest timer, and personal records will be built here.',
        icon: Icons.fitness_center_rounded,
      ),
      const PlaceholderTabScreen(
        title: 'Nutrition',
        moduleLabel: 'PHASE 7 • MODULE 5',
        description:
            'Calorie and macro logging, Philippine & standard food database, meal breakdown, and hydration history will be built here.',
        icon: Icons.restaurant_menu_rounded,
      ),
      const PlaceholderTabScreen(
        title: 'Progress',
        moduleLabel: 'PHASE 8 • MODULE 6',
        description:
            'Weight rolling averages, body circumference measurements, BMI history, and progress reports will be built here.',
        icon: Icons.show_chart_rounded,
      ),
      const PlaceholderTabScreen(
        title: 'Profile',
        moduleLabel: 'PHASE 4 & 5 • MODULES 2 & 3',
        description:
            'Supabase account settings, personal metrics, and verified BMR/TDEE/Macro calculation engine will be built here.',
        icon: Icons.person_rounded,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.cardBorder, width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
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
              icon: Icon(Icons.insights_outlined),
              selectedIcon: Icon(Icons.insights_rounded),
              label: 'Progress',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}