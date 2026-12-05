import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

/// Form tambah / ubah menu. Pop(true) bila ada perubahan.
class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({super.key, this.item});

  final Item? item;

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  late final TextEditingController _desc;
  List<Category> _categories = [];
  int? _categoryId;
  bool _available = true;
  String? _imagePath;
  bool _loadingCats = true;
  bool _busy = false;

  bool get _editing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final i = widget.item;
    _name = TextEditingController(text: i?.name ?? '');
    _price = TextEditingController(text: i != null ? i.price.toStringAsFixed(0) : '');
    _stock = TextEditingController(text: i != null ? '${i.stock}' : '');
    _desc = TextEditingController(text: i?.description ?? '');
    _categoryId = i?.categoryId;
    _available = i?.isAvailable ?? true;
    _loadCategories();
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _stock.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final res = await context.read<ApiClient>().get('/categories');
      _categories = (res['data'] as List? ?? [])
          .map((e) => Category.fromJson(e as Map<String, dynamic>))
          .toList();
      if (_categoryId != null && !_categories.any((c) => c.id == _categoryId)) {
        _categoryId = null;
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
    if (mounted) setState(() => _loadingCats = false);
  }

  Future<void> _pick() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (f != null) setState(() => _imagePath = f.path);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final api = context.read<ApiClient>();
    try {
      await api.multipart(
        _editing ? '/items/${widget.item!.id}' : '/items',
        fields: {
          if (_editing) '_method': 'PATCH',
          'category_id': '$_categoryId',
          'name': _name.text.trim(),
          'price': _price.text.trim(),
          'stock': _stock.text.trim(),
          'description': _desc.text.trim(),
          'is_available': _available ? '1' : '0',
        },
        files: {if (_imagePath != null) 'image': _imagePath!},
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus menu?'),
        content: const Text(
            'Menu yang sudah pernah dipesan tidak dihapus, hanya dinonaktifkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus', style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final res = await context.read<ApiClient>().delete('/items/${widget.item!.id}');
      if (!mounted) return;
      showSnack(context, '${res['message'] ?? 'Menu dihapus'}');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _imagePath == null ? widget.item?.imageUrl : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Ubah menu' : 'Menu baru'),
        actions: [
          if (_editing)
            IconButton(
              tooltip: 'Hapus',
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              onPressed: _busy ? null : _delete,
            ),
        ],
      ),
      body: _loadingCats
          ? const LoadingView()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: GestureDetector(
                    onTap: _pick,
                    child: Stack(
                      children: [
                        _imagePath != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: Image.file(
                                  File(_imagePath!),
                                  width: 160,
                                  height: 160,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : NetImage(preview, size: 160, radius: 18),
                        const Positioned(
                          right: 6,
                          bottom: 6,
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor: AppColors.primary,
                            child: Icon(Icons.camera_alt, size: 16, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Center(
                  child: Text('JPG/PNG, maks 2 MB',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ),
                const SizedBox(height: 16),
                Form(
                  key: _form,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(labelText: 'Nama menu'),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<int>(
                        value: _categoryId,
                        decoration: const InputDecoration(labelText: 'Kategori'),
                        items: [
                          for (final c in _categories)
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                        ],
                        onChanged: (v) => setState(() => _categoryId = v),
                        validator: (v) => v == null ? 'Pilih kategori' : null,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _price,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Harga (Rp)'),
                              validator: (v) {
                                final n = num.tryParse(v ?? '');
                                return (n == null || n < 0) ? 'Harga tidak valid' : null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _stock,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Stok'),
                              validator: (v) {
                                final n = int.tryParse(v ?? '');
                                return (n == null || n < 0) ? 'Stok tidak valid' : null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _desc,
                        maxLines: 3,
                        decoration: const InputDecoration(labelText: 'Deskripsi (opsional)'),
                      ),
                      const SizedBox(height: 6),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _available,
                        onChanged: (v) => setState(() => _available = v),
                        title: const Text('Tersedia untuk dipesan'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _busy ? null : _save,
                  child: Text(_busy ? 'Menyimpan...' : 'Simpan'),
                ),
              ],
            ),
    );
  }
}
