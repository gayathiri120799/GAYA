import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/config/app_config.dart';
import 'core/services/analytics_service.dart';
import 'core/services/firebase_auth_service.dart';
import 'core/services/subscription_service.dart';
import 'core/services/supabase_service.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/bank_repository.dart';
import 'data/repositories/user_data_repository.dart';
import 'providers/app_state_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/banking_data_provider.dart';
import 'providers/subscription_provider.dart';
import 'ui/screens/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize cloud SDKs gracefully so the app never crashes when a developer
  // runs it locally before adding their own credentials.
  await FirebaseAuthService.instance.initialize();
  await SupabaseService.instance.initialize();
  await AnalyticsService.instance.initialize();
  await SubscriptionService.instance.initialize(
    appUserId: FirebaseAuthService.instance.currentUser?.uid,
  );
  await AnalyticsService.instance.trackAppOpened();

  final userDataRepo = UserDataRepository();
  final bankRepo = BankRepository();

  final appStateProvider = AppStateProvider();
  await appStateProvider.loadPreferences();

  final authProvider = AuthProvider(userDataRepository: userDataRepo)
    ..startListening();

  final bankingProvider = BankingDataProvider(
    bankRepository: bankRepo,
    userDataRepository: userDataRepo,
  );

  final subscriptionProvider = SubscriptionProvider(
    userDataRepository: userDataRepo,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appStateProvider),
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider.value(
          value: bankingProvider..initializeCatalog(userId: authProvider.userId),
        ),
        ChangeNotifierProvider.value(
          value: subscriptionProvider..refresh(userId: authProvider.userId),
        ),
      ],
      child: const BankBridgeIndiaApp(),
    ),
  );
}

class BankBridgeIndiaApp extends StatelessWidget {
  const BankBridgeIndiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<AppStateProvider>().themeMode;

    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: const AppShell(),
    );
  }
}
