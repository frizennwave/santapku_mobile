import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../screens/admin/admin_order_detail_screen.dart';
import '../screens/order_detail_screen.dart';
import 'api_client.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

/// Dipanggil saat pesan masuk ketika aplikasi di latar belakang/tertutup.
/// Pesan berisi `notification` sudah ditampilkan sistem Android otomatis.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

/// Push notification FCM. Bila Firebase belum disiapkan, semua fungsi di sini
/// diam-diam tidak melakukan apa pun sehingga aplikasi tetap berjalan normal.
class PushService {
  PushService({required this.api, required this.auth, required this.notifications});

  final ApiClient api;
  final AuthProvider auth;
  final NotificationProvider notifications;

  Future<void>? _initFuture;
  bool _ready = false;
  String? _token;
  RemoteMessage? _pendingOpen;

  Future<void> init() => _initFuture ??= _init();

  Future<void> _init() async {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
      _ready = true;
    } catch (e) {
      debugPrint('FCM dinonaktifkan (Firebase belum siap): $e');
      return;
    }
    try {
      final fm = FirebaseMessaging.instance;
      await fm.requestPermission();
      FirebaseMessaging.onMessage.listen(_onForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(_open);
      fm.onTokenRefresh.listen((t) {
        _token = t;
        _sendToken();
      });
      _pendingOpen = await fm.getInitialMessage();
    } catch (e) {
      debugPrint('Inisialisasi FCM gagal: $e');
    }
  }

  /// Dipanggil setelah user login (atau aplikasi dibuka dengan sesi tersimpan).
  Future<void> registerForUser() async {
    await init();
    if (!_ready) return;
    try {
      _token = await FirebaseMessaging.instance.getToken();
      await _sendToken();
    } catch (e) {
      debugPrint('Gagal mengambil token FCM: $e');
    }
    final pending = _pendingOpen;
    if (pending != null) {
      _pendingOpen = null;
      // Beri waktu agar layar utama terpasang dulu.
      Future.delayed(const Duration(milliseconds: 600), () => _open(pending));
    }
  }

  Future<void> _sendToken() async {
    final token = _token;
    if (token == null || api.token == null) return;
    try {
      await api.post('/device-tokens', body: {
        'token': token,
        'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
      });
    } catch (e) {
      debugPrint('Gagal mendaftarkan token ke server: $e');
    }
  }

  /// Dipanggil sebelum logout agar perangkat ini tidak menerima push akun lama.
  Future<void> unregister() async {
    final token = _token;
    if (!_ready || token == null) return;
    try {
      await api.delete('/device-tokens', body: {'token': token});
    } catch (e) {
      debugPrint('Gagal menghapus token di server: $e');
    }
  }

  void _onForeground(RemoteMessage m) {
    notifications.refreshBadge();
    final n = m.notification;
    if (n == null) return;
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(n.title ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
            if ((n.body ?? '').isNotEmpty) Text(n.body!),
          ],
        ),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(label: 'Lihat', onPressed: () => _open(m)),
      ));
  }

  void _open(RemoteMessage m) {
    final id = int.tryParse('${m.data['transaction_id'] ?? ''}');
    final nav = navigatorKey.currentState;
    if (id == null || nav == null || !auth.isLoggedIn) return;
    final isAdmin = auth.user?.role == 'admin';
    nav.push(MaterialPageRoute(
      builder: (_) =>
          isAdmin ? AdminOrderDetailScreen(orderId: id) : OrderDetailScreen(orderId: id),
    ));
  }
}
