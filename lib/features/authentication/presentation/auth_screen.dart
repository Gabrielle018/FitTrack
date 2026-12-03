import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/ft_card.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_intro_banner.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late final AnimationController _formEntranceController;
  late final Animation<double> _formCurve;
  late final AnimationController _spinnerController;

  bool _showIntroBanner = true;
  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _errorText;
  String? _infoText;

  @override
  void initState() {
    super.initState();
    _formEntranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _formCurve = CurvedAnimation(
      parent: _formEntranceController,
      curve: Curves.easeOutCubic,
    );
    _spinnerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _spinnerController.dispose();
    _formEntranceController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onBannerFinished() {
    if (!mounted) return;
    setState(() => _showIntroBanner = false);
    _formEntranceController.forward(from: 0);
  }

  void _switchAuthMode(bool registerMode) {
    if (_isSubmitting || _isRegisterMode == registerMode) return;
    setState(() {
      _isRegisterMode = registerMode;
      _errorText = null;
      _infoText = null;
    });
  }

  String? _validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Email is required.';
    if (!trimmed.contains('@') || !trimmed.contains('.')) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final pwd = value ?? '';
    if (pwd.isEmpty) return 'Password is required.';
    if (!_isRegisterMode) return null;

    if (pwd.length < 8) {
      return 'Password must be at least 8 characters.';
    }
    if (!RegExp(r'[A-Z]').hasMatch(pwd)) {
      return 'Include at least one uppercase letter.';
    }
    if (!RegExp(r'[a-z]').hasMatch(pwd)) {
      return 'Include at least one lowercase letter.';
    }
    if (!RegExp(r'[0-9]').hasMatch(pwd)) {
      return 'Include at least one number.';
    }
    return null;
  }

  Future<void> _submit() async {
    setState(() {
      _errorText = null;
      _infoText = null;
    });

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    final authService = ref.read(authServiceProvider);

    try {
      if (_isRegisterMode) {
        await authService.signUp(
          email: _emailController.text,
          password: _passwordController.text,
          displayName: _nameController.text,
        );
        if (mounted) {
          setState(() {
            _infoText =
                'Account created. Check your email if confirmation is enabled, or sign in.';
          });
        }
      } else {
        await authService.signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorText = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final resetController =
        TextEditingController(text: _emailController.text.trim());
    String? dialogMessage;
    bool sending = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.secondaryBackground,
              title: const Text('Reset Password'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Enter your account email and we will send a password reset link.',
                    style:
                        TextStyle(color: AppColors.secondaryText, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: resetController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  if (dialogMessage != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      dialogMessage!,
                      style: const TextStyle(
                        color: AppColors.primaryAccent,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Close'),
                ),
                FilledButton(
                  onPressed: sending
                      ? null
                      : () async {
                          final email = resetController.text.trim();
                          if (!email.contains('@')) {
                            setDialogState(() {
                              dialogMessage = 'Please enter a valid email.';
                            });
                            return;
                          }
                          setDialogState(() {
                            sending = true;
                            dialogMessage = null;
                          });
                          try {
                            await ref
                                .read(authServiceProvider)
                                .sendPasswordReset(email: email);
                            setDialogState(() {
                              dialogMessage =
                                  'Password reset instructions sent to $email.';
                            });
                          } catch (e) {
                            setDialogState(() {
                              dialogMessage =
                                  e.toString().replaceFirst('Exception: ', '');
                            });
                          } finally {
                            setDialogState(() => sending = false);
                          }
                        },
                  child: Text(sending ? 'Sending...' : 'Send Link'),
                ),
              ],
            );
          },
        );
      },
    );

    resetController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Full Green on Sign In -> Upward Black Animation with Zero Remaining Green on Sign Up
          _AuthBackgroundDivider(isRegisterMode: _isRegisterMode),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: AnimatedBuilder(
                    animation: _formCurve,
                    builder: (context, _) {
                      final t = _formCurve.value;
                      return Opacity(
                        opacity: t,
                        child: Transform.translate(
                          offset: Offset(0, (1 - t) * 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryAccent
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.bolt_rounded,
                                      color: AppColors.primaryAccent,
                                      size: 28,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'FitTrack',
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineMedium,
                                      ),
                                      Text(
                                        'Training, nutrition & smart coaching',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),

                              // Animated Sign In / Sign Up Tab Switcher
                              _AuthModeSwitcher(
                                isRegisterMode: _isRegisterMode,
                                enabled: !_isSubmitting,
                                onSelect: _switchAuthMode,
                              ),
                              const SizedBox(height: 16),

                              FtCard(
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 260),
                                        switchInCurve: Curves.easeOutCubic,
                                        switchOutCurve: Curves.easeInCubic,
                                        transitionBuilder: (child, anim) {
                                          final slide = Tween<Offset>(
                                            begin: const Offset(0.06, 0),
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
                                        child: Align(
                                          key: ValueKey<bool>(_isRegisterMode),
                                          alignment: Alignment.centerLeft,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                _isRegisterMode
                                                    ? 'Create Account'
                                                    : 'Welcome Back',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleLarge,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                _isRegisterMode
                                                    ? 'Start syncing your profile, targets, and workouts.'
                                                    : 'Sign in to access your private fitness records.',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodyMedium,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 18),
                                      AnimatedSize(
                                        duration:
                                            const Duration(milliseconds: 240),
                                        curve: Curves.easeOutCubic,
                                        child: _isRegisterMode
                                            ? Column(
                                                children: [
                                                  TextFormField(
                                                    controller: _nameController,
                                                    decoration:
                                                        const InputDecoration(
                                                      labelText: 'Display Name',
                                                    ),
                                                    validator: (val) {
                                                      if (_isRegisterMode &&
                                                          (val == null ||
                                                              val
                                                                  .trim()
                                                                  .isEmpty)) {
                                                        return 'Please enter your name.';
                                                      }
                                                      return null;
                                                    },
                                                  ),
                                                  const SizedBox(height: 12),
                                                ],
                                              )
                                            : const SizedBox.shrink(),
                                      ),
                                      TextFormField(
                                        controller: _emailController,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        decoration: const InputDecoration(
                                          labelText: 'Email Address',
                                        ),
                                        validator: _validateEmail,
                                      ),
                                      const SizedBox(height: 12),
                                      TextFormField(
                                        controller: _passwordController,
                                        obscureText: _obscurePassword,
                                        decoration: InputDecoration(
                                          labelText: 'Password',
                                          suffixIcon: IconButton(
                                            onPressed: () => setState(
                                              () => _obscurePassword =
                                                  !_obscurePassword,
                                            ),
                                            icon: Icon(
                                              _obscurePassword
                                                  ? Icons
                                                      .visibility_off_outlined
                                                  : Icons.visibility_outlined,
                                            ),
                                          ),
                                        ),
                                        validator: _validatePassword,
                                      ),
                                      if (!_isRegisterMode) ...[
                                        const SizedBox(height: 6),
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: TextButton(
                                            onPressed: _isSubmitting
                                                ? null
                                                : _showForgotPasswordDialog,
                                            child: const Text(
                                              'Forgot password?',
                                              style: TextStyle(
                                                color: AppColors.primaryAccent,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ] else ...[
                                        const SizedBox(height: 8),
                                        const Text(
                                          'Use 8+ characters with uppercase, lowercase, and a number.',
                                          style: TextStyle(
                                            color: AppColors.secondaryText,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                      if (_errorText != null) ...[
                                        const SizedBox(height: 10),
                                        Text(
                                          _errorText!,
                                          style: const TextStyle(
                                            color: AppColors.error,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                      if (_infoText != null) ...[
                                        const SizedBox(height: 10),
                                        Text(
                                          _infoText!,
                                          style: const TextStyle(
                                            color: AppColors.success,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 16),
                                      FilledButton(
                                        onPressed:
                                            _isSubmitting ? null : _submit,
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              AppColors.primaryAccent,
                                          foregroundColor:
                                              AppColors.onPrimaryAccent,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 14,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                        child: AnimatedSwitcher(
                                          duration: const Duration(
                                            milliseconds: 180,
                                          ),
                                          child: Text(
                                            _isRegisterMode
                                                ? 'Sign Up'
                                                : 'Sign In',
                                            key: ValueKey<bool>(_isRegisterMode),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),

          // Loading Screen Icon Overlay when Sign In or Sign Up is tapped
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _isSubmitting
                ? _AuthLoadingOverlay(
                    key: const ValueKey<String>('auth-loading-overlay'),
                    isRegisterMode: _isRegisterMode,
                    spinnerController: _spinnerController,
                  )
                : const SizedBox.shrink(),
          ),

          if (_showIntroBanner)
            AuthIntroBanner(
              onFinished: _onBannerFinished,
            ),
        ],
      ),
    );
  }
}

class _AuthBackgroundDivider extends StatelessWidget {
  final bool isRegisterMode;

  const _AuthBackgroundDivider({required this.isRegisterMode});

  @override
  Widget build(BuildContext context) {
    final targetRise = isRegisterMode ? 1.0 : 0.0;

    return Positioned.fill(
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: targetRise),
          duration: const Duration(milliseconds: 720),
          curve: Curves.easeInOutQuart,
          builder: (context, riseProgress, _) {
            return CustomPaint(
              painter: _UpwardBlackDividerPainter(
                riseProgress: riseProgress.clamp(0.0, 1.0),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _UpwardBlackDividerPainter extends CustomPainter {
  final double riseProgress;

  const _UpwardBlackDividerPainter({
    required this.riseProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const pureBlack = Color(0xFF040505);

    // 1. Pure black base layer
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = pureBlack,
    );

    // 2. Green atmosphere behind the rising black layer (fades smoothly, never pops)
    final greenStrength = Curves.easeOut.transform(
      (1.0 - (riseProgress * 0.92)).clamp(0.0, 1.0),
    );
    if (greenStrength > 0.001) {
      final greenPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primaryAccent.withValues(alpha: 0.34 * greenStrength),
            AppColors.primaryAccent.withValues(alpha: 0.16 * greenStrength),
            AppColors.primaryBackground.withValues(alpha: 0.92 * greenStrength),
          ],
          stops: const [0.0, 0.58, 1.0],
        ).createShader(Offset.zero & size);
      canvas.drawRect(Offset.zero & size, greenPaint);
    }

    // 3. Slanted divider geometry rising smoothly from bottom to past top (-140px)
    final baseLeftY = size.height * 0.84;
    final baseRightY = size.height * 0.72;
    const topOvershoot = -140.0;

    final leftEdgeY = baseLeftY + (topOvershoot - baseLeftY) * riseProgress;
    final rightEdgeY = baseRightY + (topOvershoot - baseRightY) * riseProgress;

    final blackRisePath = Path()
      ..moveTo(0, leftEdgeY)
      ..lineTo(size.width, rightEdgeY)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    // Soft vertical gradient along the rising black edge so it sweeps smoothly
    final edgeTop = rightEdgeY.clamp(0.0, size.height);
    final blackRisePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [
          Color(0xFF080B09),
          pureBlack,
        ],
        stops: [
          (edgeTop / size.height).clamp(0.0, 0.85),
          ((edgeTop + 120.0) / size.height).clamp(0.15, 1.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(blackRisePath, blackRisePaint);

    // 4. Subtle glowing divider line that dissolves gradually near the top
    final topFade = (1.0 - ((riseProgress - 0.78) / 0.22)).clamp(0.0, 1.0);
    if (topFade > 0.01) {
      final glowPaint = Paint()
        ..color = AppColors.primaryAccent.withValues(alpha: 0.14 * topFade)
        ..strokeWidth = 6.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0)
        ..style = PaintingStyle.stroke;

      final linePaint = Paint()
        ..color = AppColors.primaryAccent.withValues(alpha: 0.42 * topFade)
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke;

      canvas.drawLine(
        Offset(0, leftEdgeY),
        Offset(size.width, rightEdgeY),
        glowPaint,
      );
      canvas.drawLine(
        Offset(0, leftEdgeY),
        Offset(size.width, rightEdgeY),
        linePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _UpwardBlackDividerPainter oldDelegate) {
    return oldDelegate.riseProgress != riseProgress;
  }
}

class _AuthModeSwitcher extends StatelessWidget {
  final bool isRegisterMode;
  final bool enabled;
  final ValueChanged<bool> onSelect;

  const _AuthModeSwitcher({
    required this.isRegisterMode,
    required this.enabled,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.secondaryBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final halfWidth = constraints.maxWidth / 2;
          return Stack(
            children: [
              AnimatedAlign(
                alignment: isRegisterMode
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                child: Container(
                  width: halfWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: enabled ? () => onSelect(false) : null,
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 180),
                          style: TextStyle(
                            color: !isRegisterMode
                                ? AppColors.onPrimaryAccent
                                : AppColors.secondaryText,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                          child: const Text('Sign In'),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: enabled ? () => onSelect(true) : null,
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 180),
                          style: TextStyle(
                            color: isRegisterMode
                                ? AppColors.onPrimaryAccent
                                : AppColors.secondaryText,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                          child: const Text('Sign Up'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AuthLoadingOverlay extends StatelessWidget {
  final bool isRegisterMode;
  final AnimationController spinnerController;

  const _AuthLoadingOverlay({
    super.key,
    required this.isRegisterMode,
    required this.spinnerController,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: AppColors.primaryBackground.withValues(alpha: 0.78),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: AppColors.primaryAccent.withValues(alpha: 0.55),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryAccent.withValues(alpha: 0.18),
                  blurRadius: 24,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 56,
                  height: 56,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      RotationTransition(
                        turns: spinnerController,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.6,
                          color: AppColors.primaryAccent,
                          backgroundColor:
                              AppColors.primaryAccent.withValues(alpha: 0.16),
                        ),
                      ),
                      const Icon(
                        Icons.bolt_rounded,
                        color: AppColors.primaryAccent,
                        size: 26,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  isRegisterMode ? 'Creating Account...' : 'Signing In...',
                  style: const TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Syncing with FitTrack',
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}