import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

import 'core/theme/app_theme.dart';
import 'core/providers/theme_provider.dart';
import 'core/providers/dashboard_provider.dart';
import 'core/providers/app_launcher_provider.dart';
import 'core/providers/system_info_provider.dart';
import 'core/providers/lock_screen_provider.dart';
import 'core/providers/taskbar_provider.dart';
import 'core/providers/system_controls_provider.dart';
import 'core/providers/notification_provider.dart';
import 'core/models/secure_apps_config.dart';
import 'core/services/app_launch_service.dart';
import 'core/services/process_manager_service.dart';
import 'features/shell/app_shell.dart';
import 'features/lock_screen/lock_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/setup/setup_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize window manager to hide system title bar and run frameless
  await windowManager.ensureInitialized();

  const WindowOptions windowOptions = WindowOptions(
    size: Size(1400, 900),
    minimumSize: Size(900, 600),
    center: true,
    backgroundColor: Colors.transparent,
    skipTaskbar: true,
    titleBarStyle: TitleBarStyle.hidden,
    windowButtonVisibility: false,
    fullScreen: true, // For Linux kiosk mode
  );

  windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
    if (Platform.isLinux) {
      await windowManager.setFullScreen(true);
    }
  });

  // Prevent any unhandled exception from crashing the entire OS!
  FlutterError.onError = (FlutterErrorDetails details) {
    debugPrint('Flutter Error: ${details.exception}');
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Async Error: $error');
    return true; // Prevent crash
  };

  // Check if first-boot setup is complete
  // Bypassed for now as requested by user
  bool isSetupComplete = true;

  runApp(BrightDashApp(isSetupComplete: isSetupComplete));
}

/// Root application widget.
/// Sets up providers for state management and the global theme.
class BrightDashApp extends StatelessWidget {
  final bool isSetupComplete;
  const BrightDashApp({super.key, required this.isSetupComplete});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(
          create: (_) => AppLauncherProvider()..scanInstalledApps(),
        ),
        ChangeNotifierProvider(
          create: (_) => SystemInfoProvider()..startMonitoring(),
        ),
        ChangeNotifierProvider(create: (_) => LockScreenProvider()),
        ChangeNotifierProvider(create: (_) => TaskbarProvider()),
        ChangeNotifierProvider(create: (_) => SystemControlsProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => SecureAppsConfig()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: 'BrightDash',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.createTheme(
              isDark: themeProvider.isDark,
              primaryColor: themeProvider.primaryColor,
            ),
            themeMode: themeProvider.themeMode,
            home: _AppGate(isSetupComplete: isSetupComplete),
          );
        },
      ),
    );
  }
}

/// Gate widget that shows LockScreen or AppShell based on lock state.
/// Also wires up security callbacks for app launching.
class _AppGate extends StatefulWidget {
  final bool isSetupComplete;
  const _AppGate({required this.isSetupComplete});

  @override
  State<_AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<_AppGate> {
  bool _initialized = false;
  bool _splashDone = false;
  late bool _setupDone;

  @override
  void initState() {
    super.initState();
    _setupDone = widget.isSetupComplete;
  }
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _wireUpSecurity();
    }
  }

  void _wireUpSecurity() {
    final config = context.read<SecureAppsConfig>();

    // Wire whitelist check into AppLaunchService.
    AppLaunchService.isAllowedCheck = (path) => config.isAppAllowed(path);

    // Wire blocked app notification.
    AppLaunchService.onBlockedApp = (name) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('⛔ $name güvenlik politikası tarafından engellendi'),
            backgroundColor: context.theme.accentRed,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    };

    // Start process monitoring.
    ProcessManagerService().startMonitoring();
  }

  @override
  Widget build(BuildContext context) {
    // Boot sequence: Splash → Lock → Shell
    if (!_splashDone) {
      return SplashScreen(
        key: const ValueKey('splash'),
        onFinished: () => setState(() => _splashDone = true),
      );
    }

    return Consumer<LockScreenProvider>(
      builder: (context, lockProvider, _) {
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 700),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (Widget child, Animation<double> animation) {
            if (child.key == const ValueKey('lock')) {
              // Lock screen slides up as it exits
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, -1), // Exits to the top
                  end: Offset.zero,
                ).animate(animation),
                child: FadeTransition(
                  opacity: animation,
                  child: child,
                ),
              );
            } else {
              // AppShell fades in and slightly scales up for a premium feel
              final scaleAnim = Tween<double>(begin: 0.98, end: 1.0).animate(animation);
              return ScaleTransition(
                scale: scaleAnim,
                child: FadeTransition(
                  opacity: animation,
                  child: child,
                ),
              );
            }
          },
          child:
              lockProvider.isLocked
                  ? const LockScreen(key: ValueKey('lock'))
                  : AppShell(
                    key: const ValueKey('shell'),
                    onLock: () => lockProvider.lock(),
                    showSetupOnStart: !_setupDone,
                  ),
        );
      },
    );
  }
}
