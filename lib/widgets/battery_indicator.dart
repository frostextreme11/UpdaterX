import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../config/theme_config.dart';

class BatteryIndicator extends StatelessWidget {
  final int level;
  final double size;
  final bool showPercentage;
  final bool animate;

  const BatteryIndicator({
    super.key,
    required this.level,
    this.size = 24,
    this.showPercentage = true,
    this.animate = true,
  });

  Color get batteryColor {
    if (level <= 20) return AppTheme.errorColor;
    if (level <= 50) return AppTheme.warningColor;
    return AppTheme.successColor;
  }

  IconData get batteryIcon {
    if (level <= 20) return Icons.battery_1_bar_rounded;
    if (level <= 40) return Icons.battery_2_bar_rounded;
    if (level <= 60) return Icons.battery_4_bar_rounded;
    if (level <= 80) return Icons.battery_5_bar_rounded;
    return Icons.battery_full_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget indicator = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: batteryColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(6),
            boxShadow: [
              BoxShadow(
                color: batteryColor.withValues(alpha: 0.3),
                blurRadius: 8,
                spreadRadius: 0,
              ),
            ],
          ),
          child: Icon(
            batteryIcon,
            color: batteryColor,
            size: size,
          ),
        ),
        if (showPercentage) ...[
          const SizedBox(width: 6),
          Text(
            '$level%',
            style: AppTheme.labelMedium.copyWith(
              color: isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );

    if (animate && level <= 20) {
      return indicator
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .shimmer(duration: 1500.ms, color: batteryColor.withValues(alpha: 0.5));
    }

    return indicator;
  }
}

class OnlineStatusIndicator extends StatelessWidget {
  final bool isOnline;
  final double size;
  final bool showLabel;

  const OnlineStatusIndicator({
    super.key,
    required this.isOnline,
    this.size = 12,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isOnline ? AppTheme.successColor : Colors.grey;

    Widget dot = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: isOnline
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.5),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
    );

    if (isOnline) {
      dot = dot
          .animate(onPlay: (c) => c.repeat())
          .shimmer(duration: 2.seconds, color: Colors.white.withValues(alpha: 0.3));
    }

    if (!showLabel) return dot;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        dot,
        const SizedBox(width: 6),
        Text(
          isOnline ? 'Online' : 'Offline',
          style: AppTheme.bodySmall.copyWith(
            color: isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
