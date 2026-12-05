import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../widgets/common.dart';

/// Instruksi pembayaran + unggah bukti (transfer / QRIS).
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.orderId});

  final int orderId;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  OrderModel? _order;
  List<PaymentAccount> _accounts = [];
  String? _error;
  bool _loading = true;
  bool _uploading = false;
  String? _downloadingId;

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
    final api = context.read<ApiClient>();
    try {
      final res = await api.get('/transactions/${widget.orderId}');
      final order = OrderModel.fromJson(res['data'] as Map<String, dynamic>);
      final acc = await api.get(
        '/payment-accounts',
        query: {'type': order.paymentMethod},
      );
      _order = order;
      _accounts = (acc['data'] as List? ?? [])
          .map((e) => PaymentAccount.fromJson(e as Map<String, dynamic>))
          .toList();
    } on ApiException catch (e) {
      _error = e.message;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _upload() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    setState(() => _uploading = true);
    try {
      await context.read<ApiClient>().multipart(
        '/transactions/${widget.orderId}/payment-proof',
        files: {'payment_proof': picked.path},
      );
      if (!mounted) return;
      showSnack(
        context,
        'Bukti pembayaran terkirim. Menunggu verifikasi admin.',
      );
      await _load();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  /// Unduh gambar QRIS ke galeri agar bisa di-scan dari aplikasi e-wallet/m-banking.
  Future<void> _downloadQris(PaymentAccount a) async {
    setState(() => _downloadingId = '${a.id}');
    final api = context.read<ApiClient>();
    try {
      List<int> bytes;
      try {
        bytes = await api.getBytes('/payment-accounts/${a.id}/download');
      } on ApiException {
        // Endpoint unduh belum ada di backend: ambil langsung dari URL gambar.
        if (a.qrisImageUrl == null) rethrow;
        final r = await http.get(Uri.parse(a.qrisImageUrl!));
        if (r.statusCode != 200)
          throw ApiException('Gagal mengunduh gambar QRIS.');
        bytes = r.bodyBytes;
      }
      await Gal.putImageBytes(
        Uint8List.fromList(bytes),
        name: 'qris-${a.id}-${DateTime.now().millisecondsSinceEpoch}',
      );
      if (mounted) {
        showSnack(
          context,
          'QRIS tersimpan di galeri. Buka e-wallet/m-banking lalu pilih scan dari galeri.',
        );
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } on GalException catch (e) {
      if (mounted) {
        showSnack(
          context,
          'Gagal menyimpan ke galeri: ${e.type.message}',
          error: true,
        );
      }
    } catch (_) {
      if (mounted) showSnack(context, 'Gagal mengunduh QRIS.', error: true);
    } finally {
      if (mounted) setState(() => _downloadingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: _loading
          ? const LoadingView()
          : _error != null || o == null
          ? ErrorView(
              message: _error ?? 'Pesanan tidak ditemukan',
              onRetry: _load,
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(
                        o.orderCode,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        rupiah(o.total),
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      StatusChip(o.paymentStatus),
                    ],
                  ),
                ),
                if (o.paymentStatus == 'lunas')
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: Text(
                      'Pembayaran sudah diverifikasi. Terima kasih!',
                      textAlign: TextAlign.center,
                    ),
                  )
                else ...[
                  if (o.paymentMethod == 'transfer') ..._transferSection(),
                  if (o.paymentMethod == 'qris') ..._qrisSection(o),
                  const SectionTitle('Bukti pembayaran'),
                  Text(
                    o.hasProof
                        ? 'Bukti sudah diunggah. Anda bisa mengganti dengan yang baru.'
                        : 'Setelah membayar, unggah foto/screenshot bukti pembayaran (JPG/PNG, maks 2 MB).',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _uploading ? null : _upload,
                    icon: const Icon(Icons.upload_rounded),
                    label: Text(
                      _uploading
                          ? 'Mengunggah...'
                          : (o.hasProof ? 'Ganti bukti' : 'Unggah bukti'),
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  List<Widget> _transferSection() {
    if (_accounts.isEmpty) {
      return [
        const SectionTitle('Rekening tujuan'),
        const Text('Belum ada rekening aktif.'),
      ];
    }
    return [
      const SectionTitle('Transfer ke salah satu rekening'),
      for (final a in _accounts)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: cardDecoration(),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      a.accountNumber ?? '-',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'a.n. ${a.accountHolder ?? '-'}',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Salin nomor',
                icon: const Icon(Icons.copy_rounded),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: a.accountNumber ?? ''));
                  showSnack(context, 'Nomor rekening disalin');
                },
              ),
            ],
          ),
        ),
    ];
  }

  List<Widget> _qrisSection(OrderModel o) {
    if (_accounts.isEmpty) {
      return [const SectionTitle('QRIS'), const Text('QRIS belum tersedia.')];
    }
    return [
      const SectionTitle('Bayar dengan QRIS'),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.warningBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'QRIS ini statis, nominal tidak terisi otomatis. Masukkan sendiri nominal ${rupiah(o.total)}.',
          style: const TextStyle(color: AppColors.warning, fontSize: 13),
        ),
      ),
      const SizedBox(height: 12),
      for (final a in _accounts)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: cardDecoration(),
          child: Column(
            children: [
              Text(a.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              LayoutBuilder(
                builder: (_, c) => NetImage(
                  a.qrisImageUrl,
                  size: c.maxWidth > 280 ? 280 : c.maxWidth,
                  radius: 8,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 9),
              OutlinedButton.icon(
                onPressed: _downloadingId == '${a.id}'
                    ? null
                    : () => _downloadQris(a),
                icon: const Icon(Icons.download_rounded),
                label: Text(
                  _downloadingId == '${a.id}' ? 'Menyimpan...' : 'Unduh QRIS',
                ),
              ),
            ],
          ),
        ),
    ];
  }
}
