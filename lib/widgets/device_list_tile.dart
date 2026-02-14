import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../config/theme_config.dart';
import '../models/device_model.dart';
import '../models/command_model.dart';
import '../providers/device_provider.dart';
import 'battery_indicator.dart';
import 'animated_card.dart';

class DeviceListTile extends StatelessWidget {
  final DeviceModel device;
  final VoidCallback onLocationTap;
  final VoidCallback onScreenshotTap;
  final VoidCallback onAudioTap;
  final VoidCallback onRecordTap;
  final VoidCallback? onFrontCameraTap;
  final VoidCallback? onRearCameraTap;
  final VoidCallback? onEditName;
  final int animationDelay;

  const DeviceListTile({
    super.key,
    required this.device,
    required this.onLocationTap,
    required this.onScreenshotTap,
    required this.onAudioTap,
    required this.onRecordTap,
    this.onFrontCameraTap,
    this.onRearCameraTap,
    this.onEditName,
    this.animationDelay = 0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Consumer<DeviceProvider>(
      builder: (context, provider, child) {
        final activeCommand = provider.getActiveCommand(device.id);
        
        return AnimatedCard(
          animationDelay: animationDelay,
          glowColor: device.isOnline ? AppTheme.successColor : Colors.grey,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row with device name and status
              Row(
                children: [
                  // Online indicator
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: device.isOnline ? AppTheme.successColor : Colors.grey,
                      shape: BoxShape.circle,
                      boxShadow: device.isOnline
                          ? [
                              BoxShadow(
                                color: AppTheme.successColor.withValues(alpha: 0.5),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ]
                          : null,
                    ),
                  ),
                  if (device.isOnline) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.successColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppTheme.successColor.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        'RUNNING',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.successColor,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 10),
                  // Device name
                  Expanded(
                    child: GestureDetector(
                      onTap: onEditName,
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              device.displayName,
                              style: AppTheme.headingSmall.copyWith(
                                color: isDark
                                    ? AppTheme.darkOnBackground
                                    : AppTheme.lightOnBackground,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (onEditName != null) ...[
                            const SizedBox(width: 6),
                            Icon(
                              Icons.edit_rounded,
                              size: 16,
                              color: theme.colorScheme.primary.withValues(alpha: 0.7),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  // Battery indicator
                  BatteryIndicator(level: device.batteryLevel),
                ],
              ),
              const SizedBox(height: 12),
              
              // Active command status (inline display)
              if (activeCommand != null)
                _buildCommandStatus(activeCommand, isDark)
              else
                Text(
                  device.isOnline
                      ? 'Currently active'
                      : 'Last seen: ${_formatLastSeen(device.lastSeen)}',
                  style: AppTheme.bodySmall.copyWith(
                    color: (isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface)
                        .withValues(alpha: 0.7),
                  ),
                ),
              
              const SizedBox(height: 16),
              // Action buttons - Row 1
              Row(
                children: [
                  _ActionButton(
                    icon: Icons.location_on_rounded,
                    label: 'Location',
                    color: AppTheme.primaryLight,
                    onTap: onLocationTap,
                    disabled: activeCommand?.isActive ?? false,
                  ),
                  const SizedBox(width: 8),
                  _ActionButton(
                    icon: Icons.screenshot_rounded,
                    label: 'Screen',
                    color: AppTheme.accentColor,
                    onTap: onScreenshotTap,
                    disabled: activeCommand?.isActive ?? false,
                  ),
                  const SizedBox(width: 8),
                  _ActionButton(
                    icon: Icons.mic_rounded,
                    label: 'Audio',
                    color: AppTheme.warningColor,
                    onTap: onAudioTap,
                    disabled: activeCommand?.isActive ?? false,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Action buttons - Row 2
              Row(
                children: [
                  _ActionButton(
                    icon: Icons.videocam_rounded,
                    label: 'Record',
                    color: AppTheme.errorColor,
                    onTap: onRecordTap,
                    disabled: activeCommand?.isActive ?? false,
                  ),
                  const SizedBox(width: 8),
                  _ActionButton(
                    icon: Icons.camera_front_rounded,
                    label: 'Front',
                    color: Colors.teal,
                    onTap: onFrontCameraTap ?? () {},
                    disabled: activeCommand?.isActive ?? false,
                  ),
                  const SizedBox(width: 8),
                  _ActionButton(
                    icon: Icons.camera_rear_rounded,
                    label: 'Rear',
                    color: Colors.indigo,
                    onTap: onRearCameraTap ?? () {},
                    disabled: activeCommand?.isActive ?? false,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCommandStatus(ActiveCommand command, bool isDark) {
    Color statusColor;
    IconData statusIcon;
    
    if (command.isFailed) {
      statusColor = AppTheme.errorColor;
      statusIcon = Icons.error_outline_rounded;
    } else if (command.isCompleted) {
      statusColor = AppTheme.successColor;
      statusIcon = Icons.check_circle_outline_rounded;
    } else {
      statusColor = AppTheme.primaryLight;
      statusIcon = Icons.sync_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (command.isActive)
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(statusColor),
              ),
            )
          else
            Icon(statusIcon, size: 16, color: statusColor),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              command.displayStatus,
              style: AppTheme.bodySmall.copyWith(
                color: statusColor,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    ).animate(target: command.isActive ? 1 : 0)
      .shimmer(duration: 1500.ms, color: statusColor.withValues(alpha: 0.1));
  }

  String _formatLastSeen(DateTime lastSeen) {
    final diff = DateTime.now().difference(lastSeen);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _ActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool disabled;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.disabled = false,
  });

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = widget.disabled ? Colors.grey : widget.color;

    return Expanded(
      child: GestureDetector(
        onTapDown: widget.disabled ? null : (_) => setState(() => _isPressed = true),
        onTapUp: widget.disabled ? null : (_) {
          setState(() => _isPressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _isPressed = false),
        child: AnimatedContainer(
          duration: AppTheme.fastAnimation,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: isDark ? 0.2 : 0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            border: Border.all(
              color: color.withValues(alpha: _isPressed ? 0.8 : 0.3),
              width: 1,
            ),
            boxShadow: _isPressed && !widget.disabled
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.4),
                      blurRadius: 12,
                      spreadRadius: 0,
                    ),
                  ]
                : null,
          ),
          transform: Matrix4.identity()..scale(_isPressed ? 0.95 : 1.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.icon,
                color: color,
                size: 20,
              ),
              const SizedBox(height: 4),
              Text(
                widget.label,
                style: AppTheme.bodySmall.copyWith(
                  color: color,
                  fontWeight: FontWeight.w500,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
