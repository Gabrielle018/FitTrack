import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class AuthIntroBanner extends StatefulWidget {
  final VoidCallback onFinished;
  final Duration holdDuration;

  const AuthIntroBanner({
    super.key,
    required this.onFinished,
    this.holdDuration = const Duration(milliseconds: 900),
  });

  @override
  State<AuthIntroBanner> createState() => _AuthIntroBannerState();
}

class _AuthIntroBannerState extends State<AuthIntroBanner>
    with TickerProviderStateMixin {
  late final AnimationController _entryController;
  late final AnimationController _pulseController;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;
  late final Animation<double> _pulseAnim;

  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    final entryCurve = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
    );
    _scaleAnim = Tween<double>(begin: 0.86, end: 1.0).animate(entryCurve);
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(entryCurve);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.10),
      end: Offset.zero,
    ).animate(entryCurve);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _pulseAnim = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    );

    _entryController.forward();

    Future.delayed(widget.holdDuration, () {
      if (!mounted || _dismissed) return;
      _dismissed = true;
      _entryController.reverse().then((_) {
        if (mounted) widget.onFinished();
      });
    });
  }

  @override
  void dispose() {
    _entryController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: Listenable.merge([_fadeAnim, _pulseAnim]),
        builder: (context, _) {
          final p = _pulseAnim.value;
          return IgnorePointer(
            child: Opacity(
              opacity: _fadeAnim.value.clamp(0.0, 1.0),
              child: Container(
                color: AppColors.primaryBackground,
                child: Center(
                  child: SlideTransition(
                    position: _slideAnim,
                    child: ScaleTransition(
                      scale: _scaleAnim,
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 28),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 22,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.cardBackground,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: AppColors.primaryAccent.withValues(
                              alpha: 0.45 + (p * 0.25),
                            ),
                            width: 1.3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primaryAccent.withValues(
                                alpha: 0.14 + (p * 0.12),
                              ),
                              blurRadius: 28 + (p * 8),
                              spreadRadius: 1.5,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Transform.scale(
                              scale: 0.96 + (p * 0.08),
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryAccent
                                      .withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppColors.primaryAccent
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.bolt_rounded,
                                  color: AppColors.primaryAccent,
                                  size: 28,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'FitTrack',
                                  style: TextStyle(
                                    color: AppColors.primaryText,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Training, nutrition & smart coaching',
                                  style: TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}