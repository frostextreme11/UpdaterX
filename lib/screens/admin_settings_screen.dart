import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../config/theme_config.dart';
import '../providers/theme_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/animated_card.dart';
import '../widgets/glowing_button.dart';

class AdminSettingsScreen extends StatelessWidget {
  const AdminSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final themeProvider = Provider.of<ThemeProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Admin Settings',
          style: AppTheme.headingSmall.copyWith(
            color: isDark ? AppTheme.darkOnBackground : AppTheme.lightOnBackground,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Theme Settings
            _buildSectionTitle('Appearance', Icons.palette_rounded, isDark),
            const SizedBox(height: 12),
            AnimatedCard(
              child: SwitchListTile(
                title: Text(
                  'Dark Mode',
                  style: AppTheme.bodyLarge.copyWith(
                    color: isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface,
                  ),
                ),
                subtitle: Text(
                  'Enable dark theme',
                  style: AppTheme.bodySmall.copyWith(
                    color: (isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface)
                        .withValues(alpha: 0.7),
                  ),
                ),
                value: themeProvider.isDarkMode,
                onChanged: (value) => themeProvider.toggleTheme(),
                activeColor: AppTheme.primaryLight,
              ),
            ).animate().fadeIn(duration: 300.ms),

            const SizedBox(height: 24),

            // Media Settings
            _buildSectionTitle('Media Settings', Icons.photo_library_rounded, isDark),
            const SizedBox(height: 12),
            AnimatedCard(
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text(
                      'Auto-Delete on Close',
                      style: AppTheme.bodyLarge.copyWith(
                        color: isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface,
                      ),
                    ),
                    subtitle: Text(
                      'Delete media from storage when closing preview.\nSave first to keep a copy.',
                      style: AppTheme.bodySmall.copyWith(
                        color: (isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface)
                            .withValues(alpha: 0.7),
                      ),
                    ),
                    value: settingsProvider.autoDeleteMedia,
                    onChanged: (value) => settingsProvider.setAutoDeleteMedia(value),
                    activeColor: AppTheme.warningColor,
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 50.ms, duration: 300.ms),

            const SizedBox(height: 24),

            // Recording Settings
            _buildSectionTitle('Recording Defaults', Icons.settings_rounded, isDark),
            const SizedBox(height: 12),
            AnimatedCard(
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      'Audio Recording Duration',
                      style: AppTheme.bodyLarge.copyWith(
                        color: isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface,
                      ),
                    ),
                    subtitle: Text(
                      '${settingsProvider.defaultAudioDuration} seconds',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.primaryLight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () {
                            if (settingsProvider.defaultAudioDuration > 5) {
                              settingsProvider.setDefaultAudioDuration(
                                settingsProvider.defaultAudioDuration - 5
                              );
                            }
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: () {
                            if (settingsProvider.defaultAudioDuration < 60) {
                              settingsProvider.setDefaultAudioDuration(
                                settingsProvider.defaultAudioDuration + 5
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    title: Text(
                      'Screen Record Duration',
                      style: AppTheme.bodyLarge.copyWith(
                        color: isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface,
                      ),
                    ),
                    subtitle: Text(
                      '${settingsProvider.defaultScreenRecordDuration} seconds',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.primaryLight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () {
                            if (settingsProvider.defaultScreenRecordDuration > 5) {
                              settingsProvider.setDefaultScreenRecordDuration(
                                settingsProvider.defaultScreenRecordDuration - 5
                              );
                            }
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: () {
                            if (settingsProvider.defaultScreenRecordDuration < 60) {
                              settingsProvider.setDefaultScreenRecordDuration(
                                settingsProvider.defaultScreenRecordDuration + 5
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 100.ms, duration: 300.ms),

            const SizedBox(height: 24),

            // Info Section
            _buildSectionTitle('Important Notes', Icons.info_rounded, isDark),
            const SizedBox(height: 12),
            AnimatedCard(
              glowColor: AppTheme.warningColor,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.warning_rounded,
                          color: AppTheme.warningColor,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'About Screen Capture',
                          style: AppTheme.bodyLarge.copyWith(
                            color: isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '• Screenshot and screen recording require user permission on the target device.\n'
                      '• Android security requires a visible notification during capture.\n'
                      '• The target device user must tap "Allow" on the permission dialog.\n'
                      '• Silent capture is not possible on modern Android due to privacy protections.',
                      style: AppTheme.bodySmall.copyWith(
                        color: (isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface)
                            .withValues(alpha: 0.8),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ).animate().fadeIn(delay: 200.ms, duration: 300.ms),

            const SizedBox(height: 24),

            // Account Info
            _buildSectionTitle('Account', Icons.account_circle_rounded, isDark),
            const SizedBox(height: 12),
            AnimatedCard(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primaryLight.withValues(alpha: 0.2),
                  child: Icon(
                    Icons.admin_panel_settings,
                    color: AppTheme.primaryLight,
                  ),
                ),
                title: Text(
                  authProvider.user?.email ?? 'Admin',
                  style: AppTheme.bodyLarge.copyWith(
                    color: isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface,
                  ),
                ),
                subtitle: Text(
                  'Administrator',
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.successColor,
                  ),
                ),
              ),
            ).animate().fadeIn(delay: 300.ms, duration: 300.ms),

            const SizedBox(height: 32),

            // Logout Button
            Center(
              child: GlowingButton(
                text: 'Logout',
                icon: Icons.logout_rounded,
                glowColor: AppTheme.errorColor,
                onPressed: () async {
                  await authProvider.logout();
                  if (context.mounted) {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  }
                },
              ),
            ).animate().fadeIn(delay: 400.ms, duration: 300.ms),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon, bool isDark) {
    return Row(
      children: [
        Icon(
          icon,
          color: AppTheme.primaryLight,
          size: 20,
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: AppTheme.bodyLarge.copyWith(
            color: isDark ? AppTheme.darkOnBackground : AppTheme.lightOnBackground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
