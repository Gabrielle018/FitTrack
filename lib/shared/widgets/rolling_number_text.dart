import 'package:flutter/material.dart';

enum RollingNumberMode {
  countUp,
  odometer,
}

class RollingNumberText extends StatelessWidget {
  final double value;
  final int fractionDigits;
  final String prefix;
  final String suffix;
  final TextStyle? style;
  final Duration duration;
  final Curve curve;
  final RollingNumberMode mode;

  const RollingNumberText({
    super.key,
    required this.value,
    this.fractionDigits = 0,
    this.prefix = '',
    this.suffix = '',
    this.style,
    this.duration = const Duration(milliseconds: 650),
    this.curve = Curves.easeOutCubic,
    this.mode = RollingNumberMode.countUp,
  });

  String _format(double v) {
    final fixed = v.toStringAsFixed(fractionDigits);
    return '$prefix$fixed$suffix';
  }

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = style ?? DefaultTextStyle.of(context).style;

    if (mode == RollingNumberMode.odometer) {
      return _OdometerNumber(
        value: value,
        fractionDigits: fractionDigits,
        prefix: prefix,
        suffix: suffix,
        style: effectiveStyle,
        duration: duration,
        curve: curve,
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: duration,
      curve: curve,
      builder: (context, animatedValue, _) {
        return Text(
          _format(animatedValue),
          style: effectiveStyle,
          maxLines: 1,
          softWrap: false,
        );
      },
    );
  }
}

class _OdometerNumber extends StatelessWidget {
  final double value;
  final int fractionDigits;
  final String prefix;
  final String suffix;
  final TextStyle style;
  final Duration duration;
  final Curve curve;

  const _OdometerNumber({
    required this.value,
    required this.fractionDigits,
    required this.prefix,
    required this.suffix,
    required this.style,
    required this.duration,
    required this.curve,
  });

  @override
  Widget build(BuildContext context) {
    final textPainter = TextPainter(
      text: TextSpan(text: '0', style: style),
      textDirection: TextDirection.ltr,
    )..layout();

    final charHeight = textPainter.height;
    final formatted = '$prefix${value.toStringAsFixed(fractionDigits)}$suffix';

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: List.generate(formatted.length, (index) {
        final ch = formatted[index];
        final digit = int.tryParse(ch);

        if (digit == null) {
          return Text(ch, style: style);
        }

        return SizedBox(
          height: charHeight,
          child: ClipRect(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: digit.toDouble()),
              duration: Duration(
                milliseconds: duration.inMilliseconds + (index * 60),
              ),
              curve: curve,
              builder: (context, pos, _) {
                final clamped = pos.clamp(0.0, 9.0);
                return Transform.translate(
                  offset: Offset(0, -clamped * charHeight),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(10, (d) {
                      return SizedBox(
                        height: charHeight,
                        child: Center(
                          child: Text('$d', style: style),
                        ),
                      );
                    }),
                  ),
                );
              },
            ),
          ),
        );
      }),
    );
  }
}