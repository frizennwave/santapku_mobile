import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../widgets/common.dart';
import 'cart_screen.dart';
import 'item_detail_screen.dart';
import 'menu_screen.dart';
import 'order_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenMenu});

  final VoidCallback onOpenMenu;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  String? _error;
  List<Category> _categories = [];
  List<Item> _popular = [];
  List<Item> _latest = [];
  List<OrderModel> _active = [];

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
      final res = await context.read<ApiClient>().get('/dashboard');
      final d = res['data'] as Map<String, dynamic>;
      List<T> list<T>(String key, T Function(Map<String, dynamic>) f) =>
          (d[key] as List? ?? [])
              .map((e) => f(e as Map<String, dynamic>))
              .toList();
      _categories = list('categories', Category.fromJson);
      _popular = list('popular_items', Item.fromJson);
      _latest = list('latest_items', Item.fromJson);
      _active = list('active_orders', OrderModel.fromJson);
    } on ApiException catch (e) {
      _error = e.message;
    }
    if (mounted) setState(() => _loading = false);
  }

  void _openItem(Item item) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ItemDetailScreen(itemId: item.id)),
    );
  }

  IconData _categoryIcon(String name) {
    final n = name.toLowerCase();
    if (n.contains('minuman')) return Icons.local_cafe_rounded;
    if (n.contains('mie') || n.contains('bakso') || n.contains('soto')) {
      return Icons.ramen_dining_rounded;
    }
    if (n.contains('nasi')) return Icons.rice_bowl_rounded;
    if (n.contains('snack') ||
        n.contains('camilan') ||
        n.contains('gorengan')) {
      return Icons.cookie_rounded;
    }
    return Icons.restaurant_rounded;
  }

  String? _resolveCategoryName(Item item) {
    final direct = item.categoryName?.trim();
    if (direct != null && direct.isNotEmpty) return direct;

    for (final c in _categories) {
      if (c.id == item.categoryId) return c.name;
    }
    return null;
  }

  bool _isSoldOut(Item item) => !item.isAvailable || item.stock <= 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final cartCount = context.watch<CartProvider>().count;
    final top = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: _loading
            ? const SafeArea(child: LoadingView())
            : _error != null
            ? SafeArea(
                child: ErrorView(message: _error!, onRetry: _load),
              )
            : RefreshIndicator(
                onRefresh: _load,
                edgeOffset: top,
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    // ===== Area biru: dari atas sampai sebelum Kategori =====
                    Container(
                      padding: EdgeInsets.fromLTRB(16, top + 12, 16, 24),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.primary, AppColors.primaryDark],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(10),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Logo + keranjang
                          Row(
                            children: [
                              const Spacer(),
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: IconButton(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const CartScreen(),
                                    ),
                                  ),
                                  icon: Badge(
                                    isLabelVisible: cartCount > 0,
                                    label: Text('$cartCount'),
                                    child: const Icon(
                                      Icons.shopping_cart_outlined,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          // Sapaan
                          Text(
                            'Halo, ${user?.name.split(' ').first ?? ''}! 👋',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Text(
                            'Mau makan apa hari ini?',
                            style: TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(height: 14),
                          // Kolom cari
                          InkWell(
                            onTap: widget.onOpenMenu,
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.search,
                                    color: AppColors.textSecondary,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Cari menu...',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          // Banner besar (di bawah kolom cari)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(20, 20, 12, 20),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.16),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.25),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Pesan dulu,\nsantap tanpa antre',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          height: 1.25,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        'Ambil pesananmu saat sudah siap,\nlangsung santap tanpa menunggu.',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 13,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.ramen_dining_rounded,
                                  size: 84,
                                  color: Colors.white.withOpacity(0.35),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 3),
                          if (_active.isNotEmpty) ...[
                            const SizedBox(height: 22),
                            const Text(
                              'Pesanan aktif',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            for (final o in _active.take(2))
                              _activeOrderCard(o),
                          ],
                        ],
                      ),
                    ),
                    // ===== Area abu-abu =====
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_categories.isNotEmpty) ...[
                            const SectionTitle('Kategori'),
                            SizedBox(
                              height: 112,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _categories.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (_, i) =>
                                    _categoryTile(_categories[i]),
                              ),
                            ),
                          ],
                          if (_popular.isNotEmpty) ...[
                            SectionTitle(
                              'Menu populer',
                              action: TextButton(
                                onPressed: widget.onOpenMenu,
                                child: const Text('Lihat semua'),
                              ),
                            ),
                            SizedBox(
                              height: 226,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _popular.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (_, i) =>
                                    _popularCard(_popular[i]),
                              ),
                            ),
                          ],
                          if (_latest.isNotEmpty) ...[
                            const SectionTitle('Menu terbaru'),
                            SizedBox(
                              height: 226,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _latest.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (_, i) => _popularCard(_latest[i]),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _activeOrderCard(OrderModel o) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: o.id)),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.orderCode,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      rupiah(o.total),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              StatusChip(o.orderStatus),
            ],
          ),
        ),
      ),
    );
  }

  Widget _categoryTile(Category c) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(c.name)),
            body: MenuScreen(initialCategoryId: c.id, embedded: true),
          ),
        ),
      ),
      child: SizedBox(
        width: 84,
        child: Column(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                _categoryIcon(c.name),
                color: AppColors.primary,
                size: 28,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              c.name,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _popularCard(Item item) {
    final categoryLabel = _resolveCategoryName(item);
    final soldOut = _isSoldOut(item);

    return InkWell(
      onTap: () => _openItem(item),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 160,
        padding: const EdgeInsets.all(8),
        decoration: cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 140,
              height: 140,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  NetImage(item.imageUrl, size: 140, radius: 10),
                  if (soldOut)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        color: Colors.black.withOpacity(0.5),
                        alignment: Alignment.center,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          child: const Text(
                            'Habis',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: soldOut ? AppColors.textSecondary : AppColors.text,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              categoryLabel ?? 'Menu',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              rupiah(item.price),
              style: TextStyle(
                color: soldOut ? AppColors.textSecondary : AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
