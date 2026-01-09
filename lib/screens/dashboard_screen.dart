import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../config/theme_config.dart';
import '../providers/auth_provider.dart';
import '../providers/device_provider.dart';
import '../models/device_model.dart';
import '../models/command_model.dart';
import '../widgets/device_list_tile.dart';
import '../widgets/update_log_card.dart';
import '../widgets/animated_card.dart';
import '../utils/animations.dart';
import 'map_screen.dart';
import 'media_viewer_screen.dart';
import 'homepage_screen.dart';
import 'admin_settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    final deviceProvider = Provider.of<DeviceProvider>(context, listen: false);
    await deviceProvider.initialize();
    setState(() => _isInitialized = true);
  }

  Future<void> _handleLogout() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        FadeSlideRoute(page: const HomepageScreen()),
        (route) => false,
      );
    }
  }

  void _showEditNameDialog(DeviceModel device) {
    final controller = TextEditingController(text: device.customName ?? device.deviceName);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        ),
        title: Text(
          'Edit Device Name',
          style: AppTheme.headingSmall.copyWith(
            color: isDark ? AppTheme.darkOnBackground : AppTheme.lightOnBackground,
          ),
        ),
        content: TextField(
          controller: controller,
          style: AppTheme.bodyLarge.copyWith(
            color: isDark ? AppTheme.darkOnBackground : AppTheme.lightOnBackground,
          ),
          decoration: InputDecoration(
            hintText: 'Enter device name',
            hintStyle: AppTheme.bodyMedium.copyWith(
              color: (isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface)
                  .withValues(alpha: 0.5),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: AppTheme.labelMedium.copyWith(
                color: isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface,
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              final deviceProvider = Provider.of<DeviceProvider>(context, listen: false);
              await deviceProvider.updateDeviceName(device.id, controller.text.trim());
              if (mounted) Navigator.pop(context);
            },
            child: Text(
              'Save',
              style: AppTheme.labelMedium.copyWith(
                color: AppTheme.primaryLight,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleDeviceAction(DeviceModel device, CommandType type) async {
    final deviceProvider = Provider.of<DeviceProvider>(context, listen: false);
    
    // Show loading
    _showLoadingDialog(_getActionTitle(type));
    
    // Send command
    final command = await deviceProvider.sendCommand(device.id, type);
    
    if (command == null) {
      if (mounted) Navigator.pop(context);
      _showErrorSnackbar('Failed to send command');
      return;
    }

    // Handle location immediately (uses current stored location)
    if (type == CommandType.location) {
      if (mounted) Navigator.pop(context);
      if (device.latitude != null && device.longitude != null) {
        Navigator.push(
          context,
          FadeSlideRoute(
            page: MapScreen(
              deviceName: device.displayName,
              latitude: device.latitude!,
              longitude: device.longitude!,
            ),
          ),
        );
      } else {
        _showErrorSnackbar('Location not available for this device');
      }
      return;
    }

    // Wait for command result
    final result = await deviceProvider.waitForCommandResult(command.id);
    
    if (mounted) Navigator.pop(context);

    if (result == null || result.hasFailed) {
      _showErrorSnackbar('Command failed or timed out');
      return;
    }

    if (result.resultUrl != null) {
      if (mounted) {
        Navigator.push(
          context,
          FadeSlideRoute(
            page: MediaViewerScreen(
              title: '${device.displayName} - ${_getActionTitle(type)}',
              mediaUrl: result.resultUrl!,
              mediaType: type,
            ),
          ),
        );
      }
    }
  }

  String _getActionTitle(CommandType type) {
    switch (type) {
      case CommandType.screenshot:
        return 'Screenshot';
      case CommandType.audio:
        return 'Audio Recording';
      case CommandType.screenRecord:
        return 'Screen Recording';
      case CommandType.location:
        return 'Location';
    }
  }

  void _showLoadingDialog(String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                  boxShadow: AppTheme.glowShadow(AppTheme.primaryLight, intensity: 0.2),
                ),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryLight),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Requesting $title...',
                style: AppTheme.bodyMedium.copyWith(
                  color: isDark ? AppTheme.darkOnBackground : AppTheme.lightOnBackground,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Please wait',
                style: AppTheme.bodySmall.copyWith(
                  color: (isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface)
                      .withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(message),
          ],
        ),
        backgroundColor: AppTheme.errorColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final deviceProvider = Provider.of<DeviceProvider>(context);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // App Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dashboard',
                          style: AppTheme.headingLarge.copyWith(
                            color: isDark
                                ? AppTheme.darkOnBackground
                                : AppTheme.lightOnBackground,
                          ),
                        ).animate().fadeIn(duration: 400.ms),
                        const SizedBox(height: 4),
                        Text(
                          'Manage your connected devices',
                          style: AppTheme.bodyMedium.copyWith(
                            color: (isDark
                                    ? AppTheme.darkOnSurface
                                    : AppTheme.lightOnSurface)
                                .withValues(alpha: 0.7),
                          ),
                        ).animate().fadeIn(delay: 100.ms, duration: 400.ms),
                      ],
                    ),
                    Row(
                      children: [
                        GlowingIconButton(
                          icon: Icons.settings_rounded,
                          onPressed: () {
                            Navigator.push(
                              context,
                              FadeSlideRoute(page: const AdminSettingsScreen()),
                            );
                          },
                          tooltip: 'Settings',
                        ).animate().fadeIn(delay: 150.ms, duration: 400.ms),
                        const SizedBox(width: 8),
                        GlowingIconButton(
                          icon: Icons.logout_rounded,
                          onPressed: _handleLogout,
                          tooltip: 'Logout',
                          glowColor: AppTheme.errorColor,
                        ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Stats Cards
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: StatsCard(
                        title: 'Devices',
                        value: '${deviceProvider.deviceCount}',
                        icon: Icons.devices_rounded,
                        color: AppTheme.primaryLight,
                        animationDelay: 200,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatsCard(
                        title: 'Online',
                        value: '${deviceProvider.onlineDeviceCount}',
                        icon: Icons.wifi_rounded,
                        color: AppTheme.successColor,
                        animationDelay: 300,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Devices Section Title
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 32, 20, 16),
                child: Row(
                  children: [
                    Icon(
                      Icons.phone_android_rounded,
                      color: theme.colorScheme.primary,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Connected Devices',
                      style: AppTheme.headingSmall.copyWith(
                        color: isDark
                            ? AppTheme.darkOnBackground
                            : AppTheme.lightOnBackground,
                      ),
                    ),
                    const Spacer(),
                    if (deviceProvider.isLoading)
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            theme.colorScheme.primary,
                          ),
                        ),
                      ),
                  ],
                ).animate().fadeIn(delay: 400.ms, duration: 400.ms),
              ),
            ),

            // Device List or Empty State
            if (!_isInitialized)
              SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              )
            else if (deviceProvider.devices.isEmpty)
              SliverToBoxAdapter(
                child: EmptyStateWidget(
                  icon: Icons.devices_other_rounded,
                  title: 'No Devices Connected',
                  subtitle: 'Install the app on other devices to start monitoring',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final device = deviceProvider.devices[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: DeviceListTile(
                          device: device,
                          animationDelay: 500 + (index * 100),
                          onEditName: () => _showEditNameDialog(device),
                          onLocationTap: () => _handleDeviceAction(device, CommandType.location),
                          onScreenshotTap: () => _handleDeviceAction(device, CommandType.screenshot),
                          onAudioTap: () => _handleDeviceAction(device, CommandType.audio),
                          onRecordTap: () => _handleDeviceAction(device, CommandType.screenRecord),
                        ),
                      );
                    },
                    childCount: deviceProvider.devices.length,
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
