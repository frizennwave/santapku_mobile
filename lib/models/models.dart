import '../core/config.dart';

double _toDouble(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse('${v ?? ''}') ?? 0;
}

int _toInt(dynamic v) {
  if (v is num) return v.toInt();
  return int.tryParse('${v ?? ''}') ?? 0;
}

bool _toBool(dynamic v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  return v == '1' || v == 'true';
}

String? _toStr(dynamic v) {
  if (v == null) return null;
  final s = v.toString();
  return s.isEmpty ? null : s;
}

/// Hasil satu halaman dari endpoint yang dipaginasi Laravel.
class Paged<T> {
  Paged({required this.items, required this.currentPage, required this.lastPage});

  final List<T> items;
  final int currentPage;
  final int lastPage;

  factory Paged.fromJson(Map<String, dynamic> json, T Function(Map<String, dynamic>) parse) {
    final list = (json['data'] as List? ?? [])
        .map((e) => parse(e as Map<String, dynamic>))
        .toList();
    return Paged(
      items: list,
      currentPage: _toInt(json['current_page'] ?? 1),
      lastPage: _toInt(json['last_page'] ?? 1),
    );
  }
}

class AppUser {
  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.photoUrl,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final String? phone;
  final String? photoUrl;

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: _toInt(j['id']),
        name: _toStr(j['name']) ?? '',
        email: _toStr(j['email']) ?? '',
        role: _toStr(j['role']) ?? 'user',
        phone: _toStr(j['phone']),
        photoUrl: fixUrl(_toStr(j['photo_url'])),
      );
}

class Category {
  Category({required this.id, required this.name, required this.type, this.description});

  final int id;
  final String name;
  final String type;
  final String? description;

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: _toInt(j['id']),
        name: _toStr(j['name']) ?? '',
        type: _toStr(j['type']) ?? '',
        description: _toStr(j['description']),
      );
}

class Item {
  Item({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.price,
    required this.stock,
    required this.isAvailable,
    this.categoryName,
    this.description,
    this.imageUrl,
  });

  static const int lowStockLimit = 5;

  final int id;
  final int categoryId;
  final String name;
  final double price;
  final int stock;
  final bool isAvailable;
  final String? categoryName;
  final String? description;
  final String? imageUrl;

  bool get soldOut => !isAvailable || stock <= 0;
  bool get lowStock => !soldOut && stock <= lowStockLimit;

  factory Item.fromJson(Map<String, dynamic> j) {
    final category = j['category'];
    return Item(
      id: _toInt(j['id']),
      categoryId: _toInt(j['category_id']),
      name: _toStr(j['name']) ?? '',
      price: _toDouble(j['price']),
      stock: _toInt(j['stock']),
      isAvailable: j.containsKey('is_available') ? _toBool(j['is_available']) : true,
      categoryName: category is Map ? _toStr(category['name']) : null,
      description: _toStr(j['description']),
      imageUrl: fixUrl(_toStr(j['image_url'])),
    );
  }
}

class CartLine {
  CartLine({
    required this.id,
    required this.itemId,
    required this.name,
    required this.price,
    required this.stock,
    required this.isAvailable,
    required this.quantity,
    required this.subtotal,
    this.note,
    this.imageUrl,
  });

  final int id;
  final int itemId;
  final String name;
  final double price;
  final int stock;
  final bool isAvailable;
  final int quantity;
  final double subtotal;
  final String? note;
  final String? imageUrl;

  factory CartLine.fromJson(Map<String, dynamic> j) => CartLine(
        id: _toInt(j['id']),
        itemId: _toInt(j['item_id']),
        name: _toStr(j['name']) ?? '',
        price: _toDouble(j['price']),
        stock: _toInt(j['stock']),
        isAvailable: _toBool(j['is_available']),
        quantity: _toInt(j['quantity']),
        subtotal: _toDouble(j['subtotal']),
        note: _toStr(j['item_note']),
        imageUrl: fixUrl(_toStr(j['image_url'])),
      );
}

class Cart {
  Cart({required this.lines, required this.totalItems, required this.total});

  final List<CartLine> lines;
  final int totalItems;
  final double total;

  factory Cart.empty() => Cart(lines: [], totalItems: 0, total: 0);

  factory Cart.fromJson(Map<String, dynamic> j) => Cart(
        lines: (j['items'] as List? ?? [])
            .map((e) => CartLine.fromJson(e as Map<String, dynamic>))
            .toList(),
        totalItems: _toInt(j['total_items']),
        total: _toDouble(j['total']),
      );
}

class OrderLine {
  OrderLine({
    required this.itemId,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
    this.note,
    this.imageUrl,
  });

  final int itemId;
  final String name;
  final int quantity;
  final double unitPrice;
  final double subtotal;
  final String? note;
  final String? imageUrl;

  factory OrderLine.fromJson(Map<String, dynamic> j) {
    final item = j['item'];
    return OrderLine(
      itemId: _toInt(j['item_id']),
      name: item is Map ? (_toStr(item['name']) ?? 'Menu') : 'Menu',
      quantity: _toInt(j['quantity']),
      unitPrice: _toDouble(j['unit_price']),
      subtotal: _toDouble(j['subtotal']),
      note: _toStr(j['item_note']),
      imageUrl: item is Map ? fixUrl(_toStr(item['image_url'])) : null,
    );
  }
}

class OrderModel {
  OrderModel({
    required this.id,
    required this.orderCode,
    required this.total,
    required this.orderStatus,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.hasProof,
    required this.lines,
    this.notes,
    this.rejectReason,
    this.createdAt,
    this.customerName,
    this.customerPhone,
  });

  /// Urutan tahap pesanan yang berjalan normal (AB-04).
  static const List<String> flow = [
    'pending',
    'diterima',
    'diproses',
    'siap_diambil',
    'selesai',
  ];

  final int id;
  final String orderCode;
  final double total;
  final String orderStatus;
  final String paymentMethod;
  final String paymentStatus;
  final bool hasProof;
  final List<OrderLine> lines;
  final String? notes;
  final String? rejectReason;
  final DateTime? createdAt;
  final String? customerName;
  final String? customerPhone;

  int get statusIndex => flow.indexOf(orderStatus);
  bool get isNegativeEnd => orderStatus == 'ditolak' || orderStatus == 'dibatalkan';
  bool get canCancel => orderStatus == 'pending';
  bool get needsPayment =>
      (paymentMethod == 'transfer' || paymentMethod == 'qris') &&
      paymentStatus != 'lunas' &&
      !isNegativeEnd;

  String get itemSummary => lines.map((l) => '${l.quantity}x ${l.name}').join(', ');

  factory OrderModel.fromJson(Map<String, dynamic> j) => OrderModel(
        id: _toInt(j['id']),
        orderCode: _toStr(j['order_code']) ?? '-',
        total: _toDouble(j['total_price']),
        orderStatus: _toStr(j['order_status']) ?? 'pending',
        paymentMethod: _toStr(j['payment_method']) ?? 'tunai',
        paymentStatus: _toStr(j['payment_status']) ?? 'belum_bayar',
        hasProof: _toBool(j['has_payment_proof']),
        lines: (j['details'] as List? ?? [])
            .map((e) => OrderLine.fromJson(e as Map<String, dynamic>))
            .toList(),
        notes: _toStr(j['notes']),
        rejectReason: _toStr(j['reject_reason']),
        createdAt: DateTime.tryParse(_toStr(j['created_at']) ?? ''),
        customerName: j['user'] is Map ? _toStr((j['user'] as Map)['name']) : null,
        customerPhone: j['user'] is Map ? _toStr((j['user'] as Map)['phone']) : null,
      );
}

class AppNotification {
  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.isRead,
    this.transactionId,
    this.createdAt,
  });

  final int id;
  final String title;
  final String message;
  bool isRead;
  final int? transactionId;
  final DateTime? createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: _toInt(j['id']),
        title: _toStr(j['title']) ?? '',
        message: _toStr(j['message']) ?? '',
        isRead: _toBool(j['is_read']),
        transactionId: j['transaction_id'] == null ? null : _toInt(j['transaction_id']),
        createdAt: DateTime.tryParse(_toStr(j['created_at']) ?? ''),
      );
}

class PaymentAccount {
  PaymentAccount({
    required this.id,
    required this.type,
    required this.name,
    this.accountNumber,
    this.accountHolder,
    this.qrisImageUrl,
    this.isActive = true,
  });

  final bool isActive;
  final int id;
  final String type;
  final String name;
  final String? accountNumber;
  final String? accountHolder;
  final String? qrisImageUrl;

  factory PaymentAccount.fromJson(Map<String, dynamic> j) => PaymentAccount(
        id: _toInt(j['id']),
        type: _toStr(j['type']) ?? '',
        name: _toStr(j['name']) ?? '',
        accountNumber: _toStr(j['account_number']),
        accountHolder: _toStr(j['account_holder']),
        qrisImageUrl: fixUrl(_toStr(j['qris_image_url'])),
        isActive: j.containsKey('is_active') ? _toBool(j['is_active']) : true,
      );
}
