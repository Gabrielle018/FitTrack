import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/ft_card.dart';

class AiCoachBanner extends StatefulWidget {
  final VoidCallback onOpenCoach;

  const AiCoachBanner({super.key, required this.onOpenCoach});

  @override
  State<AiCoachBanner> createState() => _AiCoachBannerState();
}

class _AiCoachBannerState extends State<AiCoachBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseCurve;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _pulseCurve = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseCurve,
      builder: (context, _) {
        final p = _pulseCurve.value;
        final borderAlpha = 0.35 + (p * 0.25);
        final iconScale = 0.96 + (p * 0.08);
        final chevronOffset = p * 3.0;

        return FtCard(
          onTap: widget.onOpenCoach,
          borderColor: AppColors.primaryAccent.withValues(alpha: borderAlpha),
          child: Row(
            children: [
              Transform.scale(
                scale: iconScale,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent
                        .withValues(alpha: 0.14 + (p * 0.06)),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryAccent
                            .withValues(alpha: 0.08 + (p * 0.10)),
                        blurRadius: 12 + (p * 6),
                        spreadRadius: p * 1.2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.primaryAccent,
                    size: 26,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'AI Fitness Coach',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryBackground,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'PREVIEW',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '33g protein left today. Tap to review training & recovery insights.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 13,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Transform.translate(
                offset: Offset(chevronOffset, 0),
                child: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.primaryAccent,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}