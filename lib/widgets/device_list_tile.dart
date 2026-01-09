import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../config/theme_config.dart';
import '../models/device_model.dart';
import 'battery_indicator.dart';
import 'animated_card.dart';

class DeviceListTile extends StatelessWidget {
  final DeviceModel device;
  final VoidCallback onLocationTap;
  final VoidCallback onScreenshotTap;
  final VoidCallback onAudioTap;
  final VoidCallback onRecordTap;
  final VoidCallback? onEditName;
  final int animationDelay;

  const DeviceListTile({
    super.key,
    required this.device,
    required this.onLocationTap,
    required this.onScreenshotTap,
    required this.onAudioTap,
    required this.onRecordTap,
    this.onEditName,
    this.animationDelay = 0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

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
          // Last seen info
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
          // Action buttons
          Row(
            children: [
              _ActionButton(
                icon: Icons.location_on_rounded,
                label: 'Location',
                color: AppTheme.primaryLight,
                onTap: onLocationTap,
              ),
              const SizedBox(width: 8),
              _ActionButton(
                icon: Icons.screenshot_rounded,
                label: 'Screen',
                color: AppTheme.accentColor,
                onTap: onScreenshotTap,
              ),
              const SizedBox(width: 8),
              _ActionButton(
                icon: Icons.mic_rounded,
                label: 'Audio',
                color: AppTheme.warningColor,
                onTap: onAudioTap,
              ),
              const SizedBox(width: 8),
              _ActionButton(
                icon: Icons.videocam_rounded,
                label: 'Record',
                color: AppTheme.errorColor,
                onTap: onRecordTap,
              ),
            ],
          ),
        ],
      ),
    );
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

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) {
          setState(() => _isPressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _isPressed = false),
        child: AnimatedContainer(
          duration: AppTheme.fastAnimation,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: widget.color.withValues(alpha: isDark ? 0.2 : 0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            border: Border.all(
              color: widget.color.withValues(alpha: _isPressed ? 0.8 : 0.3),
              width: 1,
            ),
            boxShadow: _isPressed
                ? [
                    BoxShadow(
                      color: widget.color.withValues(alpha: 0.4),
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
                color: widget.color,
                size: 20,
              ),
              const SizedBox(height: 4),
              Text(
                widget.label,
                style: AppTheme.bodySmall.copyWith(
                  color: widget.color,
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
