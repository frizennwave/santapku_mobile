import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

/// Kelola rekening transfer & QRIS (admin melihat semua, termasuk nonaktif).
class PaymentAccountsScreen extends StatefulWidget {
  const PaymentAccountsScreen({super.key});

  @override
  State<PaymentAccountsScreen> createState() => _PaymentAccountsScreenState();
}

class _PaymentAccountsScreenState extends State<PaymentAccountsScreen> {
  List<PaymentAccount> _items = [];
  String _filter = 'all'; // all | transfer | qris
  bool _loading = true;
  String? _error;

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
      final res = await context.read<ApiClient>().get('/payment-accounts');
      _items = (res['data'] as List? ?? [])
          .map((e) => PaymentAccount.fromJson(e as Map<String, dynamic>))
          .toList();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Gagal memuat data rekening dan QRIS.';
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _open([PaymentAccount? a]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PaymentAccountFormScreen(account: a)),
    );
    if (changed == true && mounted) _load();
  }

  Future<void> _delete(PaymentAccount a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Hapus "${a.name}"?'),
        content: const Text(
          'Metode pembayaran ini akan dihapus dari daftar akun.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<ApiClient>().delete('/payment-accounts/${a.id}');
      if (mounted) showSnack(context, 'Akun pembayaran dihapus');
      await _load();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  void _copyNumber(String number) {
    Clipboard.setData(ClipboardData(text: number));
    showSnack(context, 'Nomor rekening disalin');
  }

  String _logoAssetPath(PaymentAccount a) {
    if (a.type == 'qris') {
      return 'assets/qris.png';
    }
    final slug = a.name
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'^bank\s+'), '')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return 'assets/${slug.isEmpty ? 'bank' : slug}.png';
  }

  Widget _buildLogo(PaymentAccount a) {
    final isQris = a.type == 'qris';
    return Container(
      width: 59,
      height: 59,
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Image.asset(
        _logoAssetPath(a),
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Icon(
          isQris ? Icons.qr_code_2_rounded : Icons.account_balance_rounded,
          color: AppColors.primary,
          size: 26,
        ),
      ),
    );
  }

  Widget _buildSummaryBanner() {
    final activeCount = _items.where((e) => e.isActive).length;
    final transferCount = _items.where((e) => e.type != 'qris').length;
    final qrisCount = _items.where((e) => e.type == 'qris').length;

    return Container(
      constraints: const BoxConstraints(minHeight: 118),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withOpacity(0.82)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$activeCount dari ${_items.length} metode aktif',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$transferCount Transfer Bank • $qrisCount QRIS',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.account_balance_wallet_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    const options = [
      ('all', 'Semua'),
      ('transfer', 'Transfer'),
      ('qris', 'QRIS'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            ChoiceChip(
              label: Text(options[i].$2),
              selected: _filter == options[i].$1,
              onSelected: (_) => setState(() => _filter = options[i].$1),
              selectedColor: AppColors.primarySoft,
              labelStyle: TextStyle(
                fontWeight: FontWeight.w600,
                color: _filter == options[i].$1
                    ? AppColors.primary
                    : AppColors.textSecondary,
              ),
              side: BorderSide(
                color: _filter == options[i].$1
                    ? AppColors.primary.withOpacity(0.4)
                    : AppColors.border,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAccountCard(PaymentAccount a) {
    final isQris = a.type == 'qris';
    final number = a.accountNumber?.trim();

    return Opacity(
      opacity: a.isActive ? 1 : 0.72,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _open(a),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: cardDecoration(),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLogo(a),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  a.name,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _StatusBadge(isActive: a.isActive),
                            ],
                          ),
                          const SizedBox(height: 4),
                          if (isQris)
                            const Text(
                              'Pembayaran scan QRIS',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            )
                          else ...[
                            Text(
                              a.accountHolder ?? '-',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    number?.isNotEmpty == true ? number! : '-',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                                if (number != null && number.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(6),
                                    onTap: () => _copyNumber(number),
                                    child: const Padding(
                                      padding: EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.copy_rounded,
                                        size: 15,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      isQris
                          ? Icons.qr_code_scanner_rounded
                          : Icons.swap_horiz_rounded,
                      size: 15,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isQris ? 'QRIS' : 'Transfer Bank',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => _open(a),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: AppColors.primary,
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Ubah'),
                    ),
                    TextButton.icon(
                      onPressed: () => _delete(a),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: AppColors.danger,
                      ),
                      icon: const Icon(Icons.delete_outline, size: 16),
                      label: const Text('Hapus'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _items.where((item) {
      if (_filter == 'all') return true;
      return item.type == _filter;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Rekening & QRIS')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah akun'),
      ),
      body: _loading
          ? const LoadingView()
          : _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : _items.isEmpty
          ? const EmptyView(
              icon: Icons.account_balance_outlined,
              message: 'Belum ada rekening atau QRIS',
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  _buildSummaryBanner(),
                  const SizedBox(height: 12),
                  _buildFilterChips(),
                  const SizedBox(height: 12),
                  if (filtered.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: cardDecoration(),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.filter_list_off_rounded,
                            color: AppColors.textSecondary,
                            size: 32,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Tidak ada akun pada filter ini',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    )
                  else
                    for (var i = 0; i < filtered.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      _buildAccountCard(filtered[i]),
                    ],
                ],
              ),
            ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.primary : AppColors.warning;
    final bg = isActive
        ? AppColors.primarySoft
        : AppColors.warning.withOpacity(0.14);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isActive ? 'Aktif' : 'Nonaktif',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class PaymentAccountFormScreen extends StatefulWidget {
  const PaymentAccountFormScreen({super.key, this.account});

  final PaymentAccount? account;

  @override
  State<PaymentAccountFormScreen> createState() =>
      _PaymentAccountFormScreenState();
}

class _PaymentAccountFormScreenState extends State<PaymentAccountFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _number;
  late final TextEditingController _holder;
  late String _type;
  bool _active = true;
  String? _imagePath;
  bool _busy = false;

  bool get _editing => widget.account != null;

  @override
  void initState() {
    super.initState();
    final a = widget.account;
    _type = a?.type ?? 'transfer';
    _name = TextEditingController(text: a?.name ?? '');
    _number = TextEditingController(text: a?.accountNumber ?? '');
    _holder = TextEditingController(text: a?.accountHolder ?? '');
    _active = a?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _number.dispose();
    _holder.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final f = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
    );
    if (f != null) setState(() => _imagePath = f.path);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_type == 'qris' && !_editing && _imagePath == null) {
      showSnack(context, 'Pilih gambar QRIS terlebih dahulu', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await context.read<ApiClient>().multipart(
        _editing
            ? '/payment-accounts/${widget.account!.id}'
            : '/payment-accounts',
        fields: {
          if (_editing) '_method': 'PATCH',
          if (!_editing) 'type': _type,
          'name': _name.text.trim(),
          if (_type == 'transfer') ...{
            'account_number': _number.text.trim(),
            'account_holder': _holder.text.trim(),
          },
          'is_active': _active ? '1' : '0',
        },
        files: {
          if (_type == 'qris' && _imagePath != null) 'qris_image': _imagePath!,
        },
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isQris = _type == 'qris';

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Ubah akun pembayaran' : 'Akun pembayaran baru'),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: cardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Informasi dasar',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: _type,
                    decoration: const InputDecoration(
                      labelText: 'Jenis pembayaran',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'transfer',
                        child: Text('Transfer bank'),
                      ),
                      DropdownMenuItem(value: 'qris', child: Text('QRIS')),
                    ],
                    onChanged: _editing
                        ? null
                        : (v) => setState(() => _type = v ?? 'transfer'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _name,
                    decoration: InputDecoration(
                      labelText: isQris
                          ? 'Nama QRIS (mis. QRIS Kantin)'
                          : 'Nama bank',
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (!isQris)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Detail rekening',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _number,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Nomor rekening',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _holder,
                      decoration: const InputDecoration(
                        labelText: 'Atas nama',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Wajib diisi'
                          : null,
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Gambar kode QRIS',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Center(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: _pick,
                        child: Container(
                          width: 220,
                          height: 220,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: _imagePath != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.file(
                                    File(_imagePath!),
                                    fit: BoxFit.contain,
                                  ),
                                )
                              : NetImage(
                                  widget.account?.qrisImageUrl,
                                  size: 204,
                                  radius: 10,
                                  fit: BoxFit.contain,
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _pick,
                        icon: const Icon(Icons.image_outlined),
                        label: Text(
                          _editing ? 'Ganti gambar QRIS' : 'Pilih gambar QRIS',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: cardDecoration(),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _active,
                onChanged: (v) => setState(() => _active = v),
                title: const Text(
                  'Status aktif',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Tampilkan metode pembayaran ini kepada pemesan',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _busy ? null : _save,
                child: Text(_busy ? 'Menyimpan...' : 'Simpan perubahan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
