import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../widgets/common.dart';
import 'payment_screen.dart';

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final int orderId;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  OrderModel? _order;
  String? _error;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await context.read<ApiClient>().get(
        '/transactions/${widget.orderId}',
      );
      _order = OrderModel.fromJson(res['data'] as Map<String, dynamic>);
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Gagal memuat detail pesanan.';
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _cancel() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan pesanan?'),
        content: const Text('Pesanan yang dibatalkan tidak bisa dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tidak'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Ya, batalkan',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await context.read<ApiClient>().patch(
        '/transactions/${widget.orderId}/cancel',
      );
      if (mounted) showSnack(context, 'Pesanan dibatalkan');
      await _load();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _paymentStatusText(String status) {
    final normalized = status.replaceAll('_', ' ').trim();
    if (normalized.isEmpty) return '-';
    return normalized[0].toUpperCase() + normalized.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail pesanan')),
      body: _loading
          ? const LoadingView()
          : _error != null || o == null
          ? ErrorView(
              message: _error ?? 'Pesanan tidak ditemukan',
              onRetry: _load,
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                children: [
                  _headerCard(o),
                  const SizedBox(height: 14),
                  if (o.isNegativeEnd) _negativeStatusCard(o) else _timeline(o),
                  const SectionTitle('Item pesanan'),
                  _itemsCard(o),
                  const SectionTitle('Pembayaran'),
                  _paymentCard(o),
                  if (o.notes != null && o.notes!.trim().isNotEmpty) ...[
                    const SectionTitle('Catatan'),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: cardDecoration(),
                      child: Text(
                        o.notes!,
                        style: const TextStyle(
                          color: AppColors.text,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                  if (o.needsPayment || o.canCancel) ...[
                    const SizedBox(height: 24),
                    if (o.needsPayment)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _busy
                              ? null
                              : () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          PaymentScreen(orderId: o.id),
                                    ),
                                  );
                                  if (mounted) _load();
                                },
                          child: Text(
                            o.hasProof ? 'Lihat pembayaran' : 'Bayar sekarang',
                          ),
                        ),
                      ),
                    if (o.canCancel) ...[
                      if (o.needsPayment) const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: _busy ? null : _cancel,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: const BorderSide(color: AppColors.danger),
                          ),
                          child: _busy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.danger,
                                  ),
                                )
                              : const Text('Batalkan pesanan'),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
    );
  }

  Widget _headerCard(OrderModel o) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  o.orderCode,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatDate(o.createdAt),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusChip(o.orderStatus),
        ],
      ),
    );
  }

  Widget _negativeStatusCard(OrderModel o) {
    final msg = o.orderStatus == 'ditolak'
        ? 'Pesanan ditolak${o.rejectReason != null && o.rejectReason!.isNotEmpty ? ': ${o.rejectReason}' : '.'}'
        : 'Pesanan dibatalkan.';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withOpacity(0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.danger,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              msg,
              style: const TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemsCard(OrderModel o) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(),
      child: Column(
        children: [
          for (var i = 0; i < o.lines.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NetImage(o.lines[i].imageUrl, size: 54, radius: 10),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${o.lines[i].quantity}x ${o.lines[i].name}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        rupiah(o.lines[i].unitPrice),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      if (o.lines[i].note != null &&
                          o.lines[i].note!.trim().isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Catatan: ${o.lines[i].note}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  rupiah(o.lines[i].subtotal),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.border),
          ),
          Row(
            children: [
              const Text(
                'Total',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Text(
                rupiah(o.total),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _paymentCard(OrderModel o) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'Metode',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const Spacer(),
              Text(
                paymentMethodLabel(o.paymentMethod),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text(
                'Status',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const Spacer(),
              Text(
                _paymentStatusText(o.paymentStatus),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _timeline(OrderModel o) {
    final current = o.statusIndex;
    final steps = OrderModel.flow;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tahapan proses',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                Builder(
                  builder: (_) {
                    final isDone = i < current;
                    final isActive = i == current;
                    final isReached = i <= current;
                    final isLast = i == steps.length - 1;

                    final dotColor = isReached
                        ? AppColors.primary
                        : AppColors.border;
                    final connectorColor = i < current
                        ? AppColors.primary
                        : AppColors.border;

                    return Expanded(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: i == 0
                                    ? const SizedBox.shrink()
                                    : Container(
                                        height: 2,
                                        color: i - 1 < current
                                            ? AppColors.primary
                                            : AppColors.border,
                                      ),
                              ),
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? AppColors.primarySoft
                                      : isDone
                                      ? AppColors.primary
                                      : Colors.transparent,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: dotColor,
                                    width: isActive ? 2 : 1.5,
                                  ),
                                ),
                                child: Center(
                                  child: isDone
                                      ? const Icon(
                                          Icons.check_rounded,
                                          size: 13,
                                          color: Colors.white,
                                        )
                                      : isActive
                                      ? Container(
                                          width: 8,
                                          height: 8,
                                          decoration: const BoxDecoration(
                                            color: AppColors.primary,
                                            shape: BoxShape.circle,
                                          ),
                                        )
                                      : null,
                                ),
                              ),
                              Expanded(
                                child: isLast
                                    ? const SizedBox.shrink()
                                    : Container(
                                        height: 2,
                                        color: connectorColor,
                                      ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Text(
                              statusLabel(steps[i]),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                height: 1.25,
                                fontWeight: isActive
                                    ? FontWeight.w700
                                    : isDone
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: isReached
                                    ? AppColors.text
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
