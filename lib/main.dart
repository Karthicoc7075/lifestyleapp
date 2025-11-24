import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/onboarding_screen.dart';
import 'screens/main_screen.dart';
import 'utils/constants.dart';
import 'providers/task_provider.dart';
import 'providers/routine_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/focus_provider.dart';
import 'services/notification_service.dart';
import 'services/notification_action_handler.dart';
import 'services/notification_test_helper.dart';

late TaskProvider globalTaskProvider;
late RoutineProvider globalRoutineProvider;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize providers immediately
  globalTaskProvider = TaskProvider();
  globalRoutineProvider = RoutineProvider();
  
  debugPrint('🔔 Initializing Notification Service...');
  
  await NotificationService().init(
    onActionReceived: (response) {
      NotificationActionHandler.handleNotificationAction(
        response.payload,
        response.actionId,
        globalTaskProvider,
        globalRoutineProvider,
      );
    },
  );
  
  debugPrint('✅ Notification Service initialized');
  
  debugPrint('🔔 Requesting notification permissions...');
  await NotificationService().requestPermissions();
  debugPrint('✅ Permission request completed');
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: globalTaskProvider),
        ChangeNotifierProvider.value(value: globalRoutineProvider),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => FocusProvider()),
      ],
      child: const LifestyleApp(),
    ),
  );
}

class LifestyleApp extends StatefulWidget {
  const LifestyleApp({super.key});

  @override
  State<LifestyleApp> createState() => _LifestyleAppState();
}

class _LifestyleAppState extends State<LifestyleApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint('🔄 App resumed - reloading data to sync with background changes');
      globalTaskProvider.loadTasks();
      globalRoutineProvider.loadRoutines();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'Lifestyle App',
          debugShowCheckedModeBanner: false,
          themeMode: themeProvider.themeMode,
          theme: ThemeData(
            primaryColor: AppColors.primary,
            scaffoldBackgroundColor: AppColors.background,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.primary,
              primary: AppColors.primary,
              secondary: AppColors.secondary,
              surface: AppColors.surface,
              brightness: Brightness.light,
            ),
            textTheme: GoogleFonts.dmSansTextTheme(ThemeData.light().textTheme),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            primaryColor: AppColors.primary,
            scaffoldBackgroundColor: const Color(0xFF121212),
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.primary,
              primary: AppColors.primary,
              secondary: AppColors.secondary,
              surface: const Color(0xFF1E1E1E),
              brightness: Brightness.dark,
            ),
            textTheme: GoogleFonts.dmSansTextTheme(ThemeData.dark().textTheme),
            useMaterial3: true,
          ),
          home: FutureBuilder<bool>(
            future: _checkFirstLaunch(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              final isFirstLaunch = snapshot.data ?? true;
              return isFirstLaunch ? const OnboardingScreen() : const MainScreen();
            },
          ),
        );
      },
    );
  }

  Future<bool> _checkFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('isFirstLaunch') ?? true;
  }
}
