import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../providers/cart_provider.dart';
import '../widgets/common.dart';
import 'order_detail_screen.dart';
import 'payment_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _notes = TextEditingController();
  String _method = 'tunai';
  Set<String> _available = {'tunai'};
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _loadAccounts() async {
    try {
      final res = await context.read<ApiClient>().get('/payment-accounts');
      final accounts = (res['data'] as List? ?? []).map(
        (e) => PaymentAccount.fromJson(e as Map<String, dynamic>),
      );
      _available = {'tunai', ...accounts.map((a) => a.type)};
    } catch (_) {
      _available = {'tunai'};
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final api = context.read<ApiClient>();
    final cart = context.read<CartProvider>();
    final nav = Navigator.of(context);
    try {
      final res = await api.post(
        '/checkout',
        body: {
          'payment_method': _method,
          if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
        },
      );
      final id = (res['data'] as Map<String, dynamic>)['id'] as int;
      cart.reset();
      final needsPay = _method != 'tunai';
      nav.popUntil((r) => r.isFirst);
      nav.push(
        MaterialPageRoute(
          builder: (_) => needsPay
              ? PaymentScreen(orderId: id)
              : OrderDetailScreen(orderId: id),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) {
        showSnack(context, e.message, error: true);
        cart.load().catchError((_) {});
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>().cart;
    const methods = [
      (
        'tunai',
        'Tunai',
        'Bayar di kasir saat mengambil pesanan',
        Icons.payments_outlined,
      ),
      (
        'transfer',
        'Transfer bank',
        'Transfer lalu unggah bukti',
        Icons.account_balance_outlined,
      ),
      ('qris', 'QRIS', 'Scan QRIS lalu unggah bukti', Icons.qr_code_2_rounded),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: _loading
          ? const LoadingView()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                const Text(
                  'Ringkasan pesanan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: cardDecoration(),
                  child: Column(
                    children: [
                      for (var i = 0; i < cart.lines.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            NetImage(
                              cart.lines[i].imageUrl,
                              size: 46,
                              radius: 8,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${cart.lines[i].quantity}x ${cart.lines[i].name}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (cart.lines[i].note != null &&
                                      cart.lines[i].note!.trim().isNotEmpty)
                                    Text(
                                      'Catatan: ${cart.lines[i].note}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              rupiah(cart.lines[i].subtotal),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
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
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            rupiah(cart.total),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SectionTitle('Metode pembayaran'),
                for (final m in methods)
                  Builder(
                    builder: (_) {
                      final enabled = _available.contains(m.$1);
                      final selected = _method == m.$1;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          onTap: enabled && !_busy
                              ? () => setState(() => _method = m.$1)
                              : null,
                          borderRadius: BorderRadius.circular(12),
                          child: Opacity(
                            opacity: enabled ? 1 : 0.5,
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: cardDecoration().copyWith(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.border,
                                  width: selected ? 1.8 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppColors.primarySoft
                                          : AppColors.primarySoft.withOpacity(
                                              0.55,
                                            ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      m.$4,
                                      color: AppColors.primary,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          m.$2,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          enabled ? m.$3 : 'Belum tersedia',
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (selected)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColors.primary,
                                      size: 22,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                const SectionTitle('Catatan pesanan'),
                Container(
                  decoration: cardDecoration(),
                  child: TextField(
                    controller: _notes,
                    maxLines: 2,
                    enabled: !_busy,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: diambil jam istirahat',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.all(14),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _busy || cart.lines.isEmpty ? null : _submit,
                    child: Text(_busy ? 'Memproses...' : 'Buat pesanan'),
                  ),
                ),
              ],
            ),
    );
  }
}
