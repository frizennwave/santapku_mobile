/// Alamat API Laravel.
///
/// Emulator Android memakai 10.0.2.2 untuk menjangkau komputer host.
/// Untuk HP asli, ganti dengan IP LAN komputer, misalnya:
///   flutter run --dart-define=API_URL=http://192.168.1.10/api
const String kBaseUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://10.0.2.2/api',
);

/// URL gambar dari backend dibentuk dari APP_URL Laravel (misalnya http://localhost/...),
/// yang tidak bisa dijangkau dari emulator/HP. Fungsi ini mengganti host-nya
/// dengan host yang sama dengan [kBaseUrl].
String? fixUrl(String? url) {
  if (url == null || url.isEmpty) return null;
  final u = Uri.tryParse(url);
  final base = Uri.tryParse(kBaseUrl);
  if (u == null || base == null) return url;
  return Uri(
    scheme: base.scheme,
    host: base.host,
    port: base.hasPort ? base.port : null,
    path: u.path,
    query: u.hasQuery ? u.query : null,
  ).toString();
}
