import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../config/theme_config.dart';
import 'animated_card.dart';

class UpdateLogCard extends StatelessWidget {
  final String version;
  final String date;
  final String changes;
  final int animationDelay;
  final bool isLatest;

  const UpdateLogCard({
    super.key,
    required this.version,
    required this.date,
    required this.changes,
    this.animationDelay = 0,
    this.isLatest = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AnimatedCard(
      animationDelay: animationDelay,
      glowColor: isLatest ? AppTheme.primaryLight : null,
      enableGlow: isLatest,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: isLatest
                      ? LinearGradient(
                          colors: [
                            AppTheme.primaryLight,
                            AppTheme.primaryLight.withValues(alpha: 0.8),
                          ],
                        )
                      : null,
                  color: isLatest
                      ? null
                      : (isDark
                          ? Colors.white.withValues(alpha: 0.1)
                          : Colors.black.withValues(alpha: 0.05)),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                  boxShadow: isLatest
                      ? [
                          BoxShadow(
                            color: AppTheme.primaryLight.withValues(alpha: 0.4),
                            blurRadius: 8,
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  'v$version',
                  style: AppTheme.labelMedium.copyWith(
                    color: isLatest
                        ? Colors.white
                        : (isDark
                            ? AppTheme.darkOnSurface
                            : AppTheme.lightOnSurface),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (isLatest) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.successColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'LATEST',
                    style: AppTheme.bodySmall.copyWith(
                      color: AppTheme.successColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              Text(
                date,
                style: AppTheme.bodySmall.copyWith(
                  color: (isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface)
                      .withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            changes,
            style: AppTheme.bodyMedium.copyWith(
              color: isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class StatsCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color? color;
  final int animationDelay;

  const StatsCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.color,
    this.animationDelay = 0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = color ?? theme.colorScheme.primary;

    return AnimatedCard(
      animationDelay: animationDelay,
      glowColor: cardColor,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: cardColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
              boxShadow: [
                BoxShadow(
                  color: cardColor.withValues(alpha: 0.3),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Icon(
              icon,
              color: cardColor,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: AppTheme.headingLarge.copyWith(
                  color: isDark
                      ? AppTheme.darkOnBackground
                      : AppTheme.lightOnBackground,
                  fontSize: 28,
                ),
              ),
              Text(
                title,
                style: AppTheme.bodyMedium.copyWith(
                  color: (isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface)
                      .withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate(delay: Duration(milliseconds: animationDelay))
        .shimmer(duration: 2.seconds, delay: 500.ms,
            color: cardColor.withValues(alpha: 0.1));
  }
}
