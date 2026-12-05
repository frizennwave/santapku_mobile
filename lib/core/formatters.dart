import 'package:intl/intl.dart';

final NumberFormat _rupiah = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);

final DateFormat _dateTime = DateFormat('d MMM y, HH:mm', 'id_ID');

String rupiah(num value) => _rupiah.format(value);

String formatDate(DateTime? date) {
  if (date == null) return '-';
  return _dateTime.format(date.toLocal());
}

const Map<String, String> _statusLabels = {
  'pending': 'Menunggu',
  'diterima': 'Diterima',
  'diproses': 'Diproses',
  'siap_diambil': 'Siap diambil',
  'selesai': 'Selesai',
  'ditolak': 'Ditolak',
  'dibatalkan': 'Dibatalkan',
  'belum_bayar': 'Belum bayar',
  'menunggu_verifikasi': 'Menunggu verifikasi',
  'lunas': 'Lunas',
  'tersedia': 'Tersedia',
  'menipis': 'Stok menipis',
  'habis': 'Habis',
};

String statusLabel(String status) => _statusLabels[status] ?? status;

String paymentMethodLabel(String method) {
  switch (method) {
    case 'tunai':
      return 'Tunai';
    case 'transfer':
      return 'Transfer bank';
    case 'qris':
      return 'QRIS';
    default:
      return method;
  }
}
