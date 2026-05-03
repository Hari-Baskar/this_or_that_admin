import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get_storage/get_storage.dart';
import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'screens/report_details_screen.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'core/themes/app_theme.dart';
import 'core/themes/theme_notifier.dart';
import 'core/constants/app_strings.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Set up background message handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  runApp(const ProviderScope(child: MyApp()));
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  print("Handling a background message: ${message.messageId}");
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  @override
  void initState() {
    super.initState();
    _setupNotifications();
  }

  void _setupNotifications() {
    // 1. Foreground Handling
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (message.data['type'] == 'admin_report') {
        _showNewReportAlert(message.notification?.body ?? 'New Report Received');
      }
    });

    // 2. Background/Terminated Handling (when app is opened via notification)
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleAdminNotification(message.data);
    });

    // 3. Terminated State (check if app was opened from a notification)
    FirebaseMessaging.instance.getInitialMessage().then((RemoteMessage? message) {
      if (message != null) {
        _handleAdminNotification(message.data);
      }
    });
  }

  void _handleAdminNotification(Map<String, dynamic> data) {
    final type = data['type'];
    final reportId = data['reportId'];
    final reportType = data['reportType']; // 'opinion' or 'battle'

    if (type == 'admin_report' && reportId != null) {
      navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (context) => ReportDetailsScreen(
            reportId: reportId,
            type: reportType ?? 'opinion',
          ),
        ),
      );
    }
  }

  void _showNewReportAlert(String body) {
    final context = navigatorKey.currentContext;
    if (context != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(body),
          action: SnackBarAction(
            label: 'VIEW',
            onPressed: () {
              // Usually you'd want to pass the data here too
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final themeMode = ref.watch(themeProvider);

    return ScreenUtilInit(
      designSize: const Size(360, 690),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp(
          title: 'Versus Admin',
          debugShowCheckedModeBanner: false,
          navigatorKey: navigatorKey,
          themeMode: themeMode.value ?? ThemeMode.dark,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: authState.when(
            data: (user) {
              if (user != null) {
                return const DashboardScreen();
              }
              return const LoginScreen();
            },
            loading: () => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
            error: (e, s) => Scaffold(
              body: Center(child: Text('Error: $e')),
            ),
          ),
        );
      },
    );
  }
}

