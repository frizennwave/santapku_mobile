import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

class AdminOrderDetailScreen extends StatefulWidget {
  const AdminOrderDetailScreen({super.key, required this.orderId});

  final int orderId;

  @override
  State<AdminOrderDetailScreen> createState() => _AdminOrderDetailScreenState();
}

class _AdminOrderDetailScreenState extends State<AdminOrderDetailScreen> {
  OrderModel? _order;
  Uint8List? _proof;
  String? _proofError;
  String? _error;
  bool _loading = true;
  bool _busy = false;

  /// Transisi yang diizinkan backend (Transaction::NEXT_STATUS).
  static const _next = {
    'pending': ['diterima', 'ditolak'],
    'diterima': ['diproses'],
    'diproses': ['siap_diambil'],
    'siap_diambil': ['selesai'],
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _proofError = null;
    });
    final api = context.read<ApiClient>();
    try {
      final res = await api.get('/transactions/${widget.orderId}');
      _order = OrderModel.fromJson(res['data'] as Map<String, dynamic>);
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Gagal memuat detail pesanan.';
    }
    if (mounted) setState(() => _loading = false);
    if (_order != null && _order!.hasProof) _loadProof();
  }

  Future<void> _loadProof() async {
    try {
      final bytes = await context.read<ApiClient>().getBytes(
        '/transactions/${widget.orderId}/payment-proof',
      );
      if (mounted) setState(() => _proof = Uint8List.fromList(bytes));
    } on ApiException catch (e) {
      if (mounted) setState(() => _proofError = e.message);
    } catch (_) {
      if (mounted)
        setState(() => _proofError = 'Gagal memuat bukti pembayaran.');
    }
  }

  Future<void> _setStatus(String status, {String? reason}) async {
    setState(() => _busy = true);
    try {
      await context.read<ApiClient>().patch(
        '/transactions/${widget.orderId}/status',
        body: {'status': status, if (reason != null) 'reject_reason': reason},
      );
      if (mounted) {
        showSnack(context, 'Status diubah menjadi ${statusLabel(status)}');
      }
      await _load();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject() async {
    final ctrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tolak pesanan'),
        content: TextField(
          controller: ctrl,
          maxLength: 255,
          decoration: const InputDecoration(hintText: 'Alasan penolakan'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              if (ctrl.text.trim().isEmpty) return;
              Navigator.pop(ctx, ctrl.text.trim());
            },
            child: const Text(
              'Tolak',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (reason != null) await _setStatus('ditolak', reason: reason);
  }

  Future<void> _verifyPayment() async {
    setState(() => _busy = true);
    try {
      await context.read<ApiClient>().patch(
        '/transactions/${widget.orderId}/payment',
        body: {'payment_status': 'lunas'},
      );
      if (mounted) showSnack(context, 'Pembayaran ditandai lunas');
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

  void _showFull(Uint8List bytes) {
    showDialog<void>(
      context: context,
      builder: (ctx) =>
          Dialog(child: InteractiveViewer(child: Image.memory(bytes))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail pesanan')),
      body: _loading && o == null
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
                  const SectionTitle('Pemesan'),
                  _customerCard(o),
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
                  if (_hasActions(o)) ...[
                    const SizedBox(height: 24),
                    ..._actions(o),
                  ],
                ],
              ),
            ),
    );
  }

  bool _hasActions(OrderModel o) {
    final next = _next[o.orderStatus] ?? const <String>[];
    final hasNext = next.isNotEmpty;
    final canVerify =
        !o.isNegativeEnd &&
        o.orderStatus != 'pending' &&
        o.paymentStatus != 'lunas';
    return hasNext || canVerify;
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
        ? 'Pesanan ditolak${o.rejectReason != null && o.rejectReason!.trim().isNotEmpty ? ': ${o.rejectReason}' : '.'}'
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

  Widget _customerCard(OrderModel o) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.person_rounded,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  o.customerName ?? '-',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (o.customerPhone != null &&
                    o.customerPhone!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    o.customerPhone!,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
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
          if (o.hasProof) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: AppColors.border),
            ),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Bukti pembayaran',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 10),
            if (_proof != null)
              GestureDetector(
                onTap: () => _showFull(_proof!),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    _proof!,
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              )
            else if (_proofError != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _proofError!,
                  style: const TextStyle(color: AppColors.danger),
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),
          ] else if (o.paymentMethod != 'tunai' &&
              o.paymentStatus != 'lunas' &&
              !o.isNegativeEnd) ...[
            const SizedBox(height: 10),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Pemesan belum mengunggah bukti pembayaran.',
                style: TextStyle(
                  color: AppColors.warning,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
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

  List<Widget> _actions(OrderModel o) {
    final widgets = <Widget>[];
    final next = _next[o.orderStatus] ?? const <String>[];

    for (final s in next) {
      if (s == 'ditolak') continue;
      if (widgets.isNotEmpty) widgets.add(const SizedBox(height: 10));
      widgets.add(
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _busy ? null : () => _setStatus(s),
            child: Text(
              s == 'diterima'
                  ? 'Terima pesanan'
                  : 'Ubah ke "${statusLabel(s)}"',
            ),
          ),
        ),
      );
    }

    if (next.contains('ditolak')) {
      if (widgets.isNotEmpty) widgets.add(const SizedBox(height: 10));
      widgets.add(
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _busy ? null : _reject,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger),
            ),
            child: const Text('Tolak pesanan'),
          ),
        ),
      );
    }

    final canVerify =
        !o.isNegativeEnd &&
        o.orderStatus != 'pending' &&
        o.paymentStatus != 'lunas';
    if (canVerify) {
      if (widgets.isNotEmpty) widgets.add(const SizedBox(height: 10));
      widgets.add(
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _busy ? null : _verifyPayment,
            icon: const Icon(Icons.verified_rounded),
            label: Text(
              o.paymentMethod == 'tunai'
                  ? 'Tandai lunas (tunai)'
                  : 'Verifikasi pembayaran',
            ),
          ),
        ),
      );
    }

    return widgets;
  }
}
