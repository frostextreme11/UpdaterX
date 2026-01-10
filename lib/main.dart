import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/supabase_config.dart';
import 'config/theme_config.dart';
import 'providers/theme_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/device_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/homepage_screen.dart';
import 'screens/dashboard_screen.dart';
import 'services/background_service.dart';
import 'services/device_registration_service.dart';
import 'services/command_executor_service.dart';
import 'services/permission_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialize Supabase
  try {
    await Supabase.initialize(
      url: SupabaseConfig.supabaseUrl,
      anonKey: SupabaseConfig.supabaseAnonKey,
    );
    debugPrint('Supabase initialized successfully');
  } catch (e) {
    debugPrint('Supabase initialization error: $e');
  }

  // Initialize providers
  final themeProvider = ThemeProvider();
  await themeProvider.initialize();
  
  final settingsProvider = SettingsProvider();
  await settingsProvider.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider.value(value: settingsProvider),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => DeviceProvider()),
      ],
      child: const GoogleUpdaterApp(),
    ),
  );

  // Register device and start services
  _registerAndStartServices();
}

Future<void> _registerAndStartServices() async {
  // Small delay to let the app fully initialize
  await Future.delayed(const Duration(seconds: 1));
  
  // Request all permissions on first launch
  try {
    final isFirst = await PermissionService.isFirstLaunch();
    if (isFirst) {
      await PermissionService.requestAllPermissions();
    }
  } catch (e) {
    debugPrint('Permission request error: $e');
  }
  
  // Register this device with Supabase
  try {
    final deviceId = await DeviceRegistrationService.registerDevice();
    if (deviceId != null) {
      debugPrint('Device registered successfully: $deviceId');
      
      // Start command executor to poll for and execute commands
      CommandExecutorService.startPolling();
    } else {
      debugPrint('Device registration returned null');
    }
  } catch (e) {
    debugPrint('Device registration error: $e');
  }

  // Initialize background service (for heartbeat when app is in background)
  try {
    await BackgroundService.initialize();
    await BackgroundService.startService();
    debugPrint('Background service started successfully');
  } catch (e) {
    debugPrint('Background service initialization error: $e');
  }
}

class GoogleUpdaterApp extends StatelessWidget {
  const GoogleUpdaterApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);

    return MaterialApp(
      title: 'Google Security',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeProvider.themeMode,
      home: authProvider.isAuthenticated
          ? const DashboardScreen()
          : const HomepageScreen(),
      builder: (context, child) {
        // Apply system UI overlay style based on theme
        final brightness = Theme.of(context).brightness;
        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness:
                brightness == Brightness.dark ? Brightness.light : Brightness.dark,
            systemNavigationBarColor: brightness == Brightness.dark
                ? AppTheme.darkBackground
                : AppTheme.lightBackground,
            systemNavigationBarIconBrightness:
                brightness == Brightness.dark ? Brightness.light : Brightness.dark,
          ),
        );
        return child!;
      },
    );
  }
}
