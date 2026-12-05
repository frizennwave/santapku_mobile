import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/models.dart';

class CartProvider extends ChangeNotifier {
  CartProvider(this.api);

  final ApiClient api;
  Cart cart = Cart.empty();
  bool loading = false;

  int get count => cart.totalItems;

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      final res = await api.get('/cart');
      cart = Cart.fromJson(res['data'] as Map<String, dynamic>);
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void _apply(Map<String, dynamic> res) {
    cart = Cart.fromJson(res['data'] as Map<String, dynamic>);
    notifyListeners();
  }

  Future<void> add(int itemId, int quantity, {String? note}) async {
    final res = await api.post('/cart/items', body: {
      'item_id': itemId,
      'quantity': quantity,
      if (note != null && note.isNotEmpty) 'item_note': note,
    });
    _apply(res);
  }

  Future<void> setQuantity(int lineId, int quantity) async {
    final res = await api.patch('/cart/items/$lineId', body: {'quantity': quantity});
    _apply(res);
  }

  Future<void> remove(int lineId) async {
    final res = await api.delete('/cart/items/$lineId');
    _apply(res);
  }

  void reset() {
    cart = Cart.empty();
    notifyListeners();
  }
}
