import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class _FloatingTextSlide {
  final IconData icon;
  final String badge;
  final String title;
  final String description;
  final Alignment alignment;
  final TextAlign textAlign;
  final CrossAxisAlignment crossAxisAlignment;

  const _FloatingTextSlide({
    required this.icon,
    required this.badge,
    required this.title,
    required this.description,
    required this.alignment,
    required this.textAlign,
    required this.crossAxisAlignment,
  });
}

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
  late final PageController _pageController;
  late final AnimationController _screenFlowController;
  late final AnimationController _breathController;

  late final Animation<double> _screenOpacity;
  late final Animation<double> _breathCurve;

  int _currentSlide = 0;
  bool _isExiting = false;

  static const List<_FloatingTextSlide> _slides = [
    _FloatingTextSlide(
      icon: Icons.bolt_rounded,
      badge: 'FITTRACK INTRO',
      title: 'Training, nutrition & smart coaching',
      description:
          'Swipe or tap next to see how FitTrack flows across your daily routines.',
      alignment: Alignment(0.72, -0.54),
      textAlign: TextAlign.right,
      crossAxisAlignment: CrossAxisAlignment.end,
    ),
    _FloatingTextSlide(
      icon: Icons.fitness_center_rounded,
      badge: 'WORKOUT LOGGER',
      title: 'Log sets, reps & lift volume effortlessly',
      description:
          'Filter muscles fast, step weights and reps cleanly, and keep every session synced.',
      alignment: Alignment(-0.72, 0.56),
      textAlign: TextAlign.left,
      crossAxisAlignment: CrossAxisAlignment.start,
    ),
    _FloatingTextSlide(
      icon: Icons.restaurant_rounded,
      badge: 'NUTRITION & HYDRATION',
      title: 'Track calories, macros & daily water',
      description:
          'Watch your daily energy, protein, carbs, fat, and 250 ml hydration progress move in real time.',
      alignment: Alignment(0.72, 0.34),
      textAlign: TextAlign.right,
      crossAxisAlignment: CrossAxisAlignment.end,
    ),
    _FloatingTextSlide(
      icon: Icons.auto_awesome_rounded,
      badge: 'CONSISTENCY & AI COACH',
      title: 'Stay consistent with smart guidance',
      description:
          'Review weekly momentum and get quick coaching check-ins tailored to your day.',
      alignment: Alignment(-0.72, -0.44),
      textAlign: TextAlign.left,
      crossAxisAlignment: CrossAxisAlignment.start,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    _screenFlowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _screenOpacity = CurvedAnimation(
      parent: _screenFlowController,
      curve: Curves.easeInOutCubic,
    );

    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _breathCurve = CurvedAnimation(
      parent: _breathController,
      curve: Curves.easeInOutSine,
    );

    _screenFlowController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _screenFlowController.dispose();
    _breathController.dispose();
    super.dispose();
  }

  Future<void> _goToSlide(int index) async {
    if (_isExiting) return;
    final target = index.clamp(0, _slides.length - 1);
    await _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 680),
      curve: Curves.easeInOutCubic,
    );
  }

  Future<void> _handleNextTap() async {
    if (_isExiting) return;
    if (_currentSlide < _slides.length - 1) {
      await _goToSlide(_currentSlide + 1);
    } else {
      await _finishIntro();
    }
  }

  Future<void> _finishIntro() async {
    if (_isExiting) return;
    setState(() => _isExiting = true);
    await _screenFlowController.reverse();
    if (mounted) {
      widget.onFinished();
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeSlide = _slides[_currentSlide];
    final isLastSlide = _currentSlide == _slides.length - 1;

    return Positioned.fill(
      child: AnimatedBuilder(
        animation: Listenable.merge([_screenOpacity, _breathCurve]),
        builder: (context, _) {
          final breath = _breathCurve.value;

          return Opacity(
            opacity: _screenOpacity.value.clamp(0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: activeSlide.alignment,
                  radius: 1.25,
                  colors: [
                    AppColors.primaryAccent.withValues(
                      alpha: 0.16 + (breath * 0.06),
                    ),
                    AppColors.primaryBackground,
                    const Color(0xFF040505),
                  ],
                  stops: const [0.0, 0.58, 1.0],
                ),
              ),
              child: SafeArea(
                child: Stack(
                  children: [
                    // Swipe gesture layer across the entire screen
                    Positioned.fill(
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: _slides.length,
                        physics: const BouncingScrollPhysics(),
                        onPageChanged: (index) {
                          setState(() => _currentSlide = index);
                        },
                        itemBuilder: (_, _) => GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: _handleNextTap,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),

                    // Minimal top bar: Brand wordmark + Skip
                    Positioned(
                      top: 8,
                      left: 20,
                      right: 20,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.bolt_rounded,
                                color: AppColors.primaryAccent,
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'FitTrack',
                                style: TextStyle(
                                  color: AppColors.primaryText,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ],
                          ),
                          TextButton(
                            onPressed: _finishIntro,
                            child: const Text(
                              'Skip',
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Free-floating animated full text (no card container)
                    Positioned.fill(
                      top: 64,
                      bottom: 112,
                      left: 24,
                      right: 24,
                      child: IgnorePointer(
                        child: AnimatedAlign(
                          alignment: activeSlide.alignment,
                          duration: const Duration(milliseconds: 760),
                          curve: Curves.easeInOutCubic,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 340),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 520),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              transitionBuilder: (child, anim) {
                                final slide = Tween<Offset>(
                                  begin: const Offset(0, 0.14),
                                  end: Offset.zero,
                                ).animate(anim);
                                return FadeTransition(
                                  opacity: anim,
                                  child: SlideTransition(
                                    position: slide,
                                    child: child,
                                  ),
                                );
                              },
                              child: Column(
                                key: ValueKey<int>(_currentSlide),
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment:
                                    activeSlide.crossAxisAlignment,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        activeSlide.icon,
                                        color: AppColors.primaryAccent,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        activeSlide.badge,
                                        style: const TextStyle(
                                          color: AppColors.primaryAccent,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    activeSlide.title,
                                    textAlign: activeSlide.textAlign,
                                    style: const TextStyle(
                                      color: AppColors.primaryText,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      height: 1.18,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    activeSlide.description,
                                    textAlign: activeSlide.textAlign,
                                    style: const TextStyle(
                                      color: AppColors.secondaryText,
                                      fontSize: 14,
                                      height: 1.48,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Bottom controls: Dots + Next / Continue button
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 16,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(_slides.length, (i) {
                              final active = i == _currentSlide;
                              return GestureDetector(
                                onTap: () => _goToSlide(i),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 420),
                                  curve: Curves.easeInOutCubic,
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  width: active ? 24 : 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: active
                                        ? AppColors.primaryAccent
                                        : AppColors.cardBorder,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _handleNextTap,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primaryAccent,
                                foregroundColor: AppColors.onPrimaryAccent,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: Icon(
                                isLastSlide
                                    ? Icons.arrow_forward_rounded
                                    : Icons.arrow_forward_ios_rounded,
                                size: 17,
                              ),
                              label: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                child: Text(
                                  isLastSlide ? 'Continue to Sign In' : 'Next',
                                  key: ValueKey<bool>(isLastSlide),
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
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}