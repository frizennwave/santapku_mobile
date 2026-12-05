import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/formatters.dart';
import '../core/theme.dart';
import '../providers/notification_provider.dart';
import '../widgets/common.dart';
import 'order_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.orderBuilder});

  /// Layar tujuan saat notifikasi pesanan diketuk (default: detail pesanan user).
  final Widget Function(int orderId)? orderBuilder;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<NotificationProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          if (p.unread > 0)
            TextButton(
              onPressed: () async {
                try {
                  await context.read<NotificationProvider>().markAllRead();
                } on ApiException catch (e) {
                  if (context.mounted) showSnack(context, e.message, error: true);
                }
              },
              child: const Text('Tandai semua'),
            ),
        ],
      ),
      body: p.loading && p.items.isEmpty
          ? const LoadingView()
          : p.error != null && p.items.isEmpty
              ? ErrorView(message: p.error!, onRetry: p.load)
              : p.items.isEmpty
                  ? const EmptyView(
                      icon: Icons.notifications_none_rounded, message: 'Belum ada notifikasi')
                  : RefreshIndicator(
                      onRefresh: p.load,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: p.items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final n = p.items[i];
                          return InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              context.read<NotificationProvider>().markRead(n);
                              if (n.transactionId != null) {
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => widget.orderBuilder != null
                                            ? widget.orderBuilder!(n.transactionId!)
                                            : OrderDetailScreen(orderId: n.transactionId!)));
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: cardDecoration().copyWith(
                                color: n.isRead ? AppColors.card : AppColors.primarySoft,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(n.title,
                                            style: const TextStyle(fontWeight: FontWeight.w700)),
                                      ),
                                      if (!n.isRead)
                                        const Icon(Icons.circle,
                                            size: 10, color: AppColors.primary),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(n.message),
                                  const SizedBox(height: 6),
                                  Text(formatDate(n.createdAt),
                                      style: const TextStyle(
                                          color: AppColors.textSecondary, fontSize: 12)),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
