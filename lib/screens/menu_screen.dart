import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../models/models.dart';
import '../providers/cart_provider.dart';
import '../widgets/common.dart';
import '../widgets/item_card.dart';
import 'cart_screen.dart';
import 'item_detail_screen.dart';

/// Daftar menu dengan pencarian dan filter kategori.
/// [embedded] = true bila dipakai di dalam Scaffold lain (tanpa AppBar sendiri).
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key, this.initialCategoryId, this.embedded = false});

  final int? initialCategoryId;
  final bool embedded;

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<Category> _categories = [];
  List<Item> _items = [];
  int? _category;
  int _page = 1;
  int _lastPage = 1;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategoryId;
    _loadCategories();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final res = await context.read<ApiClient>().get('/categories');
      if (!mounted) return;
      setState(() {
        _categories = (res['data'] as List? ?? [])
            .map((e) => Category.fromJson(e as Map<String, dynamic>))
            .toList();
      });
    } catch (_) {}
  }

  Future<Paged<Item>> _fetch(int page) async {
    final res = await context.read<ApiClient>().get(
      '/items',
      query: {
        'search': _search.text.trim(),
        'category': _category,
        'page': page,
        'per_page': 15,
      },
    );
    return Paged.fromJson(res['data'] as Map<String, dynamic>, Item.fromJson);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await _fetch(1);
      _items = p.items;
      _page = p.currentPage;
      _lastPage = p.lastPage;
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Gagal memuat menu.';
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _more() async {
    if (_loadingMore || _page >= _lastPage) return;
    setState(() => _loadingMore = true);
    try {
      final p = await _fetch(_page + 1);
      _items = [..._items, ...p.items];
      _page = p.currentPage;
      _lastPage = p.lastPage;
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted)
        showSnack(context, 'Gagal memuat menu tambahan.', error: true);
    }
    if (mounted) setState(() => _loadingMore = false);
  }

  void _onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), _load);
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = context.watch<CartProvider>().count;
    final body = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _search,
            builder: (_, value, __) => TextField(
              controller: _search,
              onChanged: _onSearch,
              decoration: InputDecoration(
                hintText: 'Cari menu...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: value.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _search.clear();
                          _debounce?.cancel();
                          _load();
                        },
                        icon: const Icon(Icons.close, size: 18),
                      )
                    : null,
              ),
            ),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('Semua'),
                  selected: _category == null,
                  onSelected: (_) {
                    setState(() => _category = null);
                    _load();
                  },
                ),
              ),
              for (final c in _categories)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(c.name),
                    selected: _category == c.id,
                    onSelected: (_) {
                      setState(() => _category = c.id);
                      _load();
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _loading
              ? const LoadingView()
              : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : _items.isEmpty
              ? const EmptyView(
                  icon: Icons.search_off_rounded,
                  message: 'Menu tidak ditemukan',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 0.72,
                              ),
                          delegate: SliverChildBuilderDelegate((_, i) {
                            final item = _items[i];
                            return ItemCard(
                              item: item,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ItemDetailScreen(itemId: item.id),
                                ),
                              ),
                            );
                          }, childCount: _items.length),
                        ),
                      ),
                      if (_page < _lastPage)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            child: _loadingMore
                                ? const LoadingView()
                                : SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton(
                                      onPressed: _more,
                                      child: const Text('Muat lagi'),
                                    ),
                                  ),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );

    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu'),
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
      body: body,
    );
  }
}
