import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../../widgets/item_card.dart';
import 'categories_screen.dart';
import 'item_form_screen.dart';

/// Daftar semua menu (termasuk yang nonaktif) untuk admin.
class AdminMenuScreen extends StatefulWidget {
  const AdminMenuScreen({super.key});

  @override
  State<AdminMenuScreen> createState() => _AdminMenuScreenState();
}

class _AdminMenuScreenState extends State<AdminMenuScreen> {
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
      _error = 'Gagal memuat daftar menu.';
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

  Future<void> _openForm([Item? item]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ItemFormScreen(item: item)),
    );
    if (changed == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola menu'),
        actions: [
          IconButton(
            tooltip: 'Kelola kategori',
            icon: const Icon(Icons.category_outlined),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CategoriesScreen()),
              );
              if (mounted) {
                _loadCategories();
                _load();
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Menu baru'),
      ),
      body: Column(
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
                    icon: Icons.restaurant_menu_rounded,
                    message: 'Belum ada menu',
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
                                showAvailability: true,
                                onTap: () => _openForm(item),
                              );
                            }, childCount: _items.length),
                          ),
                        ),
                        if (_page < _lastPage)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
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
      ),
    );
  }
}
