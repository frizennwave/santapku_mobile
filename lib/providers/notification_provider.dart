import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/models.dart';

class NotificationProvider extends ChangeNotifier {
  NotificationProvider(this.api);

  final ApiClient api;
  List<AppNotification> items = [];
  int unread = 0;
  bool loading = false;
  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final res = await api.get('/notifications', query: {'per_page': 50});
      items = (res['data'] as List? ?? [])
          .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
          .toList();
      unread = (res['unread_count'] as num?)?.toInt() ?? 0;
    } on ApiException catch (e) {
      error = e.message;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Hanya memperbarui angka lencana, tanpa spinner.
  Future<void> refreshBadge() async {
    try {
      final res = await api.get('/notifications', query: {'per_page': 1, 'unread': 1});
      unread = (res['unread_count'] as num?)?.toInt() ?? unread;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> markRead(AppNotification n) async {
    if (n.isRead) return;
    n.isRead = true;
    if (unread > 0) unread--;
    notifyListeners();
    try {
      await api.patch('/notifications/${n.id}/read');
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    await api.patch('/notifications/read-all');
    for (final n in items) {
      n.isRead = true;
    }
    unread = 0;
    notifyListeners();
  }

  void reset() {
    items = [];
    unread = 0;
    notifyListeners();
  }
}
