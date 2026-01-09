import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../config/theme_config.dart';

class AnimatedCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? glowColor;
  final EdgeInsets padding;
  final double borderRadius;
  final bool enableGlow;
  final int animationDelay;

  const AnimatedCard({
    super.key,
    required this.child,
    this.onTap,
    this.glowColor,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = AppTheme.radiusMedium,
    this.enableGlow = true,
    this.animationDelay = 0,
  });

  @override
  State<AnimatedCard> createState() => _AnimatedCardState();
}

class _AnimatedCardState extends State<AnimatedCard> {
  bool _isPressed = false;
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final glowColor = widget.glowColor ?? theme.colorScheme.primary;

    return GestureDetector(
      onTapDown: widget.onTap != null ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: widget.onTap != null
          ? (_) {
              setState(() => _isPressed = false);
              widget.onTap!();
            }
          : null,
      onTapCancel: widget.onTap != null ? () => setState(() => _isPressed = false) : null,
      child: MouseRegion(
        onEnter: widget.onTap != null ? (_) => setState(() => _isHovered = true) : null,
        onExit: widget.onTap != null ? (_) => setState(() => _isHovered = false) : null,
        child: AnimatedContainer(
          duration: AppTheme.fastAnimation,
          padding: widget.padding,
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(
              color: _isHovered && widget.enableGlow
                  ? glowColor.withValues(alpha: 0.5)
                  : Colors.transparent,
              width: 1.5,
            ),
            boxShadow: [
              if (widget.enableGlow && (_isHovered || _isPressed))
                BoxShadow(
                  color: glowColor.withValues(alpha: _isPressed ? 0.4 : 0.25),
                  blurRadius: _isPressed ? 25 : 15,
                  spreadRadius: _isPressed ? 2 : 0,
                ),
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          transform: Matrix4.identity()..scale(_isPressed ? 0.98 : 1.0),
          child: widget.child,
        ),
      ),
    )
        .animate(delay: Duration(milliseconds: widget.animationDelay))
        .fadeIn(duration: 400.ms)
        .slideY(begin: 0.1, end: 0, duration: 400.ms, curve: Curves.easeOutCubic);
  }
}

class GlowingIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final Color? glowColor;
  final Color? iconColor;
  final double size;
  final String? tooltip;

  const GlowingIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.glowColor,
    this.iconColor,
    this.size = 48,
    this.tooltip,
  });

  @override
  State<GlowingIconButton> createState() => _GlowingIconButtonState();
}

class _GlowingIconButtonState extends State<GlowingIconButton> {
  bool _isPressed = false;
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final glowColor = widget.glowColor ?? theme.colorScheme.primary;
    final iconColor = widget.iconColor ?? glowColor;

    Widget button = GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: AnimatedContainer(
          duration: AppTheme.fastAnimation,
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: isDark
                ? glowColor.withValues(alpha: 0.15)
                : glowColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(widget.size / 2),
            border: Border.all(
              color: _isHovered
                  ? glowColor.withValues(alpha: 0.6)
                  : glowColor.withValues(alpha: 0.3),
              width: 1.5,
            ),
            boxShadow: [
              if (_isHovered || _isPressed)
                BoxShadow(
                  color: glowColor.withValues(alpha: _isPressed ? 0.5 : 0.3),
                  blurRadius: _isPressed ? 20 : 12,
                  spreadRadius: _isPressed ? 2 : 0,
                ),
            ],
          ),
          transform: Matrix4.identity()..scale(_isPressed ? 0.92 : 1.0),
          child: Icon(
            widget.icon,
            color: iconColor,
            size: widget.size * 0.5,
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}
