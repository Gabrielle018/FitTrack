import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/ft_card.dart';

class WaterTrackerCard extends StatelessWidget {
  final int consumedMl;
  final int targetMl;
  final VoidCallback onAddCup;
  final VoidCallback onRemoveCup;
  final int flowCycle;

  const WaterTrackerCard({
    super.key,
    required this.consumedMl,
    required this.targetMl,
    required this.onAddCup,
    required this.onRemoveCup,
    this.flowCycle = 0,
  });

  @override
  Widget build(BuildContext context) {
    final ratio =
        targetMl > 0 ? (consumedMl / targetMl).clamp(0.0, 1.0) : 0.0;
    final liters = (consumedMl / 1000).toStringAsFixed(2);
    final targetLiters = (targetMl / 1000).toStringAsFixed(1);

    return FtCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, anim) => ScaleTransition(
                  scale: Tween<double>(begin: 0.85, end: 1.0).animate(
                    CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
                  ),
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: Container(
                  key: ValueKey<String>('$consumedMl-$flowCycle'),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.waterColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.water_drop_rounded,
                    color: AppColors.waterColor,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hydration',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Text(
                        '$liters L / $targetLiters L daily goal',
                        key: ValueKey<String>('$liters-$targetLiters-$flowCycle'),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: consumedMl > 0 ? onRemoveCup : null,
                tooltip: 'Remove 250 ml',
                icon: const Icon(Icons.remove_circle_outline_rounded),
                color: AppColors.secondaryText,
              ),
              IconButton.filled(
                onPressed: onAddCup,
                tooltip: 'Add 250 ml',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.waterColor,
                  foregroundColor: AppColors.primaryBackground,
                ),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TweenAnimationBuilder<double>(
            key: ValueKey<String>('water-bar-$flowCycle-$ratio'),
            tween: Tween<double>(begin: 0.0, end: ratio),
            duration: const Duration(milliseconds: 560),
            curve: Curves.easeOutCubic,
            builder: (context, animatedRatio, _) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: animatedRatio,
                  minHeight: 8,
                  backgroundColor: AppColors.secondaryBackground,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.waterColor,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}