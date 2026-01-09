import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../config/theme_config.dart';
import '../providers/auth_provider.dart';
import '../widgets/glowing_button.dart';
import '../widgets/animated_card.dart';
import '../utils/animations.dart';
import 'dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.login(
      _emailController.text.trim(),
      _passwordController.text,
    );

    if (success && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        FadeSlideRoute(page: const DashboardScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back button
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Icon(
                  Icons.arrow_back_rounded,
                  color: isDark
                      ? AppTheme.darkOnBackground
                      : AppTheme.lightOnBackground,
                ),
              ).animate().fadeIn(duration: 300.ms),

              const SizedBox(height: 40),

              // Header
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.primaryLight,
                            AppTheme.accentColor,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppTheme.glowShadow(
                          AppTheme.primaryLight,
                          intensity: 0.4,
                        ),
                      ),
                      child: const Icon(
                        Icons.admin_panel_settings_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                    )
                        .animate()
                        .fadeIn(duration: 500.ms)
                        .scale(begin: const Offset(0.8, 0.8)),
                    const SizedBox(height: 24),
                    GradientText(
                      text: 'Admin Access',
                      style: AppTheme.headingLarge,
                    ).animate().fadeIn(delay: 100.ms, duration: 500.ms),
                    const SizedBox(height: 8),
                    Text(
                      'Sign in to manage your devices',
                      style: AppTheme.bodyMedium.copyWith(
                        color: (isDark
                                ? AppTheme.darkOnSurface
                                : AppTheme.lightOnSurface)
                            .withValues(alpha: 0.7),
                      ),
                    ).animate().fadeIn(delay: 200.ms, duration: 500.ms),
                  ],
                ),
              ),

              const SizedBox(height: 48),

              // Login Form
              AnimatedCard(
                animationDelay: 300,
                glowColor: AppTheme.primaryLight,
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Email field
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        style: AppTheme.bodyLarge.copyWith(
                          color: isDark
                              ? AppTheme.darkOnBackground
                              : AppTheme.lightOnBackground,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Email',
                          labelStyle: AppTheme.bodyMedium.copyWith(
                            color: (isDark
                                    ? AppTheme.darkOnSurface
                                    : AppTheme.lightOnSurface)
                                .withValues(alpha: 0.7),
                          ),
                          prefixIcon: Icon(
                            Icons.email_outlined,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your email';
                          }
                          if (!value.contains('@')) {
                            return 'Please enter a valid email';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 20),

                      // Password field
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        style: AppTheme.bodyLarge.copyWith(
                          color: isDark
                              ? AppTheme.darkOnBackground
                              : AppTheme.lightOnBackground,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          labelStyle: AppTheme.bodyMedium.copyWith(
                            color: (isDark
                                    ? AppTheme.darkOnSurface
                                    : AppTheme.lightOnSurface)
                                .withValues(alpha: 0.7),
                          ),
                          prefixIcon: Icon(
                            Icons.lock_outlined,
                            color: theme.colorScheme.primary,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: (isDark
                                      ? AppTheme.darkOnSurface
                                      : AppTheme.lightOnSurface)
                                  .withValues(alpha: 0.7),
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your password';
                          }
                          if (value.length < 6) {
                            return 'Password must be at least 6 characters';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 12),

                      // Error message
                      if (authProvider.error != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.errorColor.withValues(alpha: 0.1),
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusSmall),
                            border: Border.all(
                              color: AppTheme.errorColor.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline_rounded,
                                color: AppTheme.errorColor,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  authProvider.error!,
                                  style: AppTheme.bodySmall.copyWith(
                                    color: AppTheme.errorColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                            .animate()
                            .fadeIn()
                            .shake(hz: 3, duration: 400.ms),

                      const SizedBox(height: 24),

                      // Login button
                      GlowingButton(
                        text: 'Sign In',
                        icon: Icons.login_rounded,
                        onPressed: _handleLogin,
                        isLoading: authProvider.isLoading,
                        height: 56,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Security note
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.security_rounded,
                      size: 16,
                      color: (isDark
                              ? AppTheme.darkOnSurface
                              : AppTheme.lightOnSurface)
                          .withValues(alpha: 0.5),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Secured with end-to-end encryption',
                      style: AppTheme.bodySmall.copyWith(
                        color: (isDark
                                ? AppTheme.darkOnSurface
                                : AppTheme.lightOnSurface)
                            .withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 500.ms, duration: 500.ms),
            ],
          ),
        ),
      ),
    );
  }
}
