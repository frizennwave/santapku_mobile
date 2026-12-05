import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'core/push_service.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/notification_provider.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');

  final api = ApiClient();
  final auth = AuthProvider(api);
  final notifications = NotificationProvider(api);

  // Push FCM (tidak error bila Firebase belum disiapkan).
  final push = PushService(api: api, auth: auth, notifications: notifications);
  auth.onLoggedIn = push.registerForUser;
  auth.onBeforeLogout = push.unregister;

  auth.init();

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<CartProvider>(create: (_) => CartProvider(api)),
        ChangeNotifierProvider<NotificationProvider>.value(value: notifications),
      ],
      child: const SantapKuApp(),
    ),
  );
}

class SantapKuApp extends StatelessWidget {
  const SantapKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SantapKu',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: messengerKey,
      theme: buildTheme(),
      home: const _Gate(),
    );
  }
}

/// Memilih layar awal berdasarkan status login dan peran.
class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.ready) return const SplashScreen();
    if (!auth.isLoggedIn) return const LoginScreen();
    if (auth.user!.role == 'admin') return const AdminShell();
    return const MainShell();
  }
}
