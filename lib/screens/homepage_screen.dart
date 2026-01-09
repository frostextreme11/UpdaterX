import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../config/app_constants.dart';
import '../config/theme_config.dart';
import '../widgets/animated_card.dart';
import '../widgets/update_log_card.dart';
import '../utils/animations.dart';
import 'settings_screen.dart';

class HomepageScreen extends StatelessWidget {
  const HomepageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Custom App Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Logo and title
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppTheme.primaryLight,
                                AppTheme.accentColor,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: AppTheme.glowShadow(
                              AppTheme.primaryLight,
                              intensity: 0.3,
                            ),
                          ),
                          child: const Icon(
                            Icons.update_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        )
                            .animate()
                            .fadeIn(duration: 500.ms)
                            .scale(begin: const Offset(0.8, 0.8)),
                        const SizedBox(width: 12),
                        GradientText(
                          text: AppConstants.appName,
                          style: AppTheme.headingMedium,
                        ).animate().fadeIn(delay: 100.ms, duration: 500.ms),
                      ],
                    ),
                    // Settings button
                    GlowingIconButton(
                      icon: Icons.settings_rounded,
                      onPressed: () {
                        Navigator.push(
                          context,
                          FadeSlideRoute(page: const SettingsScreen()),
                        );
                      },
                      tooltip: 'Settings',
                    ).animate().fadeIn(delay: 200.ms, duration: 500.ms),
                  ],
                ),
              ),
            ),

            // Banner Section
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _BannerCard(),
              ),
            ),

            // Update Log Section Title
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 32, 20, 16),
                child: Row(
                  children: [
                    Icon(
                      Icons.history_rounded,
                      color: theme.colorScheme.primary,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Update Log',
                      style: AppTheme.headingSmall.copyWith(
                        color: isDark
                            ? AppTheme.darkOnBackground
                            : AppTheme.lightOnBackground,
                      ),
                    ),
                  ],
                ).animate().fadeIn(delay: 400.ms, duration: 500.ms),
              ),
            ),

            // Update Log Cards
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final log = AppConstants.updateLogs[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: UpdateLogCard(
                        version: log['version']!,
                        date: log['date']!,
                        changes: log['changes']!,
                        isLatest: index == 0,
                        animationDelay: 500 + (index * 100),
                      ),
                    );
                  },
                  childCount: AppConstants.updateLogs.length,
                ),
              ),
            ),

            // Bottom padding
            const SliverToBoxAdapter(
              child: SizedBox(height: 40),
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedCard(
      animationDelay: 300,
      glowColor: AppTheme.primaryLight,
      padding: EdgeInsets.zero,
      borderRadius: AppTheme.radiusLarge,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.primaryLight.withValues(alpha: isDark ? 0.3 : 0.15),
              AppTheme.accentColor.withValues(alpha: isDark ? 0.2 : 0.1),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.successColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppTheme.successColor,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.successColor.withValues(alpha: 0.5),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Active',
                        style: AppTheme.bodySmall.copyWith(
                          color: AppTheme.successColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              AppConstants.bannerTitle,
              style: AppTheme.headingMedium.copyWith(
                color: isDark
                    ? AppTheme.darkOnBackground
                    : AppTheme.lightOnBackground,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppConstants.bannerSubtitle,
              style: AppTheme.bodyMedium.copyWith(
                color: (isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface)
                    .withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                _InfoChip(
                  icon: Icons.devices_rounded,
                  label: 'Multi-Device',
                ),
                const SizedBox(width: 10),
                _InfoChip(
                  icon: Icons.security_rounded,
                  label: 'Secure',
                ),
                const SizedBox(width: 10),
                _InfoChip(
                  icon: Icons.speed_rounded,
                  label: 'Real-time',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTheme.bodySmall.copyWith(
              color: isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
