import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../providers/cart_provider.dart';
import '../widgets/common.dart';
import 'cart_screen.dart';

class ItemDetailScreen extends StatefulWidget {
  const ItemDetailScreen({super.key, required this.itemId});

  final int itemId;

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  Item? _item;
  String? _error;
  bool _loading = true;
  bool _adding = false;
  int _qty = 1;
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await context.read<ApiClient>().get(
        '/items/${widget.itemId}',
      );
      _item = Item.fromJson(res['data'] as Map<String, dynamic>);
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Gagal memuat detail menu.';
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _add() async {
    if (_item == null || _item!.soldOut) return;
    setState(() => _adding = true);
    try {
      await context.read<CartProvider>().add(
        _item!.id,
        _qty,
        note: _note.text.trim(),
      );
      if (!mounted) return;
      showSnack(context, '${_item!.name} ditambahkan ke keranjang');
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Gagal menambahkan ke keranjang.', error: true);
      }
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    final cartCount = context.watch<CartProvider>().count;
    final desc = item?.description?.trim();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail menu'),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CartScreen()),
            ),
            icon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
        ],
      ),
      body: _loading
          ? const LoadingView()
          : _error != null || item == null
          ? ErrorView(message: _error ?? 'Menu tidak ditemukan', onRetry: _load)
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      AspectRatio(
                        aspectRatio: 16 / 10,
                        child: LayoutBuilder(
                          builder: (_, c) => Stack(
                            fit: StackFit.expand,
                            children: [
                              NetImage(
                                item.imageUrl,
                                size: c.maxWidth,
                                radius: 10,
                              ),
                              if (item.soldOut)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    color: Colors.black54,
                                    alignment: Alignment.center,
                                    child: const Text(
                                      'Habis',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (item.categoryName != null &&
                          item.categoryName!.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          item.categoryName!,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Text(
                            rupiah(item.price),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: item.soldOut
                                  ? AppColors.textSecondary
                                  : AppColors.primary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            item.soldOut ? 'Habis' : 'Stok ${item.stock}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: item.soldOut
                                  ? AppColors.danger
                                  : item.lowStock
                                  ? AppColors.warning
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      if (desc != null && desc.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          desc,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                            height: 1.45,
                          ),
                        ),
                      ],
                      if (!item.soldOut) ...[
                        const SectionTitle('Catatan'),
                        TextField(
                          controller: _note,
                          maxLength: 255,
                          enabled: !_adding,
                          decoration: const InputDecoration(
                            hintText: 'Contoh: tidak pedas',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: AppColors.border)),
                    ),
                    child: item.soldOut
                        ? const SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: null,
                              child: Text('Stok habis'),
                            ),
                          )
                        : Row(
                            children: [
                              QtyStepper(
                                value: _qty,
                                min: 1,
                                max: item.stock,
                                onChanged: (v) => setState(() => _qty = v),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: _adding ? null : _add,
                                  child: Text(
                                    _adding
                                        ? 'Menambahkan...'
                                        : 'Tambah ke keranjang',
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
    );
  }
}
