import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../config/app_constants.dart';
import '../config/theme_config.dart';
import '../providers/theme_provider.dart';
import '../widgets/animated_card.dart';
import '../widgets/glowing_button.dart';
import '../utils/animations.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _versionTapCount = 0;
  DateTime? _lastTapTime;

  void _handleVersionTap() {
    final now = DateTime.now();

    // Reset count if more than 1.5 seconds have passed since last tap
    if (_lastTapTime != null &&
        now.difference(_lastTapTime!).inMilliseconds > 1500) {
      _versionTapCount = 0;
    }

    _lastTapTime = now;
    _versionTapCount++;

    if (_versionTapCount >= AppConstants.secretLoginTapCount) {
      _versionTapCount = 0;
      Navigator.push(
        context,
        FadeSlideRoute(page: const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Settings',
          style: AppTheme.headingSmall.copyWith(
            color: isDark ? AppTheme.darkOnBackground : AppTheme.lightOnBackground,
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: isDark ? AppTheme.darkOnBackground : AppTheme.lightOnBackground,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Appearance Section
          _SectionTitle(title: 'Appearance', delay: 0),
          const SizedBox(height: 12),
          AnimatedCard(
            animationDelay: 100,
            padding: const EdgeInsets.all(4),
            child: SwitchListTile(
              title: Text(
                'Dark Mode',
                style: AppTheme.bodyLarge.copyWith(
                  color: isDark
                      ? AppTheme.darkOnBackground
                      : AppTheme.lightOnBackground,
                  fontWeight: FontWeight.w500,
                ),
              ),
              subtitle: Text(
                isDark ? 'Dark theme enabled' : 'Light theme enabled',
                style: AppTheme.bodySmall.copyWith(
                  color: (isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface)
                      .withValues(alpha: 0.7),
                ),
              ),
              secondary: AnimatedContainer(
                duration: AppTheme.normalAnimation,
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppTheme.primaryDark.withValues(alpha: 0.2)
                      : AppTheme.primaryLight.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: (isDark ? AppTheme.primaryDark : AppTheme.primaryLight)
                          .withValues(alpha: 0.3),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Icon(
                  isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  color: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
                ),
              ),
              value: isDark,
              onChanged: (_) => themeProvider.toggleTheme(),
              activeColor: AppTheme.primaryDark,
            ),
          ),

          const SizedBox(height: 32),

          // About Section
          _SectionTitle(title: 'About', delay: 200),
          const SizedBox(height: 12),
          AnimatedCard(
            animationDelay: 300,
            padding: const EdgeInsets.all(4),
            child: ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryLight,
                      AppTheme.accentColor,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: AppTheme.glowShadow(
                    AppTheme.primaryLight,
                    intensity: 0.2,
                  ),
                ),
                child: const Icon(
                  Icons.update_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              title: Text(
                AppConstants.appName,
                style: AppTheme.bodyLarge.copyWith(
                  color: isDark
                      ? AppTheme.darkOnBackground
                      : AppTheme.lightOnBackground,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                AppConstants.appDescription,
                style: AppTheme.bodySmall.copyWith(
                  color: (isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface)
                      .withValues(alpha: 0.7),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Version card with secret login
          GestureDetector(
            onTap: _handleVersionTap,
            child: AnimatedCard(
              animationDelay: 400,
              padding: const EdgeInsets.all(4),
              child: ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.accentColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.info_outline_rounded,
                    color: AppTheme.accentColor,
                    size: 24,
                  ),
                ),
                title: Text(
                  'Version',
                  style: AppTheme.bodyLarge.copyWith(
                    color: isDark
                        ? AppTheme.darkOnBackground
                        : AppTheme.lightOnBackground,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  'v${AppConstants.appVersion}',
                  style: AppTheme.bodySmall.copyWith(
                    color: (isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface)
                        .withValues(alpha: 0.7),
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: (isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface)
                      .withValues(alpha: 0.5),
                ),
              ),
            ),
          ),

          const SizedBox(height: 48),

          // // Hint for secret login (subtle)
          // Center(
          //   child: Text(
          //     'Tap version 3 times for admin access',
          //     style: AppTheme.bodySmall.copyWith(
          //       color: (isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface)
          //           .withValues(alpha: 0.3),
          //     ),
          //   ),
          // ).animate().fadeIn(delay: 600.ms, duration: 500.ms),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final int delay;

  const _SectionTitle({required this.title, required this.delay});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Text(
      title,
      style: AppTheme.labelMedium.copyWith(
        color: (isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface)
            .withValues(alpha: 0.6),
        letterSpacing: 0.5,
      ),
    ).animate(delay: Duration(milliseconds: delay)).fadeIn(duration: 400.ms);
  }
}
