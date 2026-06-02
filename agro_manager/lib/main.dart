import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Import Providers
import 'providers/shop_provider.dart';
import 'providers/product_provider.dart';
import 'providers/people_provider.dart';
import 'providers/purchase_provider.dart';
import 'providers/sales_provider.dart';
import 'providers/security_provider.dart';

// Import Themes & Screens
import 'core/theme/app_theme.dart';
import 'features/setup/presentation/pages/setup_wizard_page.dart';
import 'features/security/presentation/pages/security_page.dart';
import 'features/dashboard/presentation/pages/dashboard_page.dart';

void main() async {
  // Ensure Flutter engine integrations are initialized
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ShopProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => PeopleProvider()),
        ChangeNotifierProvider(create: (_) => PurchaseProvider()),
        ChangeNotifierProvider(create: (_) => SalesProvider()),
        ChangeNotifierProvider(create: (_) => SecurityProvider()),
      ],
      child: const AgroManagerApp(),
    ),
  );
}

class AgroManagerApp extends StatefulWidget {
  const AgroManagerApp({super.key});

  @override
  State<AgroManagerApp> createState() => _AgroManagerAppState();
}

class _AgroManagerAppState extends State<AgroManagerApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    
    // Check initial boot states asynchronously on launch
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Provider.of<ShopProvider>(context, listen: false).checkInitialization();
      await Provider.of<SecurityProvider>(context, listen: false).loadSecurityConfig();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // Lock the application if moved to background to ensure high security compliance!
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      Provider.of<SecurityProvider>(context, listen: false).lockApp();
    }
  }

  @override
  Widget build(BuildContext context) {
    final shopProv = context.watch<ShopProvider>();
    final theme = AppTheme.lightTheme;

    return MaterialApp(
      title: 'Agro Manager',
      theme: theme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system, // Dynamically follow phone's dark mode setting
      debugShowCheckedModeBanner: false,
      home: shopProv.isLoading
          ? const Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('🌿', style: TextStyle(fontSize: 48)),
                    SizedBox(height: 16),
                    CircularProgressIndicator(),
                  ],
                ),
              ),
            )
          : !shopProv.isInitialized
              ? const SetupWizardPage() // Boot Shop Configuration setup
              : const SecurityPage(
                  child: DashboardPage(), // Locked by Security PIN/Biometric guard gate!
                ),
    );
  }
}
