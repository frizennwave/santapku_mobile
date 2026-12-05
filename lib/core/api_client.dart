import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'config.dart';

class ApiException implements Exception {
  ApiException(this.message, [this.statusCode]);

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Pembungkus HTTP untuk REST API SantapKu.
/// Semua error dilempar sebagai [ApiException] dengan pesan yang siap ditampilkan.
class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Token Sanctum; diisi AuthProvider setelah login.
  String? token;

  /// Dipanggil saat server menjawab 401 padahal token terpasang (token kedaluwarsa/dicabut).
  void Function()? onUnauthorized;

  static const String _offline =
      'Tidak dapat terhubung ke server. Periksa koneksi dan alamat API.';

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Uri _uri(String path, Map<String, dynamic>? query) {
    final uri = Uri.parse('$kBaseUrl$path');
    if (query == null || query.isEmpty) return uri;
    final q = <String, String>{};
    query.forEach((key, value) {
      if (value != null && '$value'.isNotEmpty) q[key] = '$value';
    });
    return uri.replace(queryParameters: {...uri.queryParameters, ...q});
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? query}) {
    return _run(() => _client.get(_uri(path, query), headers: _headers));
  }

  Future<Map<String, dynamic>> post(String path, {Map<String, dynamic>? body}) {
    return _run(() => _client.post(
          _uri(path, null),
          headers: {..._headers, 'Content-Type': 'application/json'},
          body: jsonEncode(body ?? {}),
        ));
  }

  Future<Map<String, dynamic>> patch(String path, {Map<String, dynamic>? body}) {
    return _run(() => _client.patch(
          _uri(path, null),
          headers: {..._headers, 'Content-Type': 'application/json'},
          body: jsonEncode(body ?? {}),
        ));
  }

  Future<Map<String, dynamic>> put(String path, {Map<String, dynamic>? body}) {
    return _run(() => _client.put(
          _uri(path, null),
          headers: {..._headers, 'Content-Type': 'application/json'},
          body: jsonEncode(body ?? {}),
        ));
  }

  Future<Map<String, dynamic>> delete(String path, {Map<String, dynamic>? body}) {
    return _run(() => _client.delete(
          _uri(path, null),
          headers: {..._headers, if (body != null) 'Content-Type': 'application/json'},
          body: body == null ? null : jsonEncode(body),
        ));
  }

  /// Kirim multipart/form-data (unggah gambar). Method selalu POST;
  /// untuk endpoint PUT/PATCH sertakan field `_method`.
  Future<Map<String, dynamic>> multipart(
    String path, {
    Map<String, String> fields = const {},
    Map<String, String> files = const {},
  }) {
    return _run(() async {
      final request = http.MultipartRequest('POST', _uri(path, null));
      request.headers.addAll(_headers);
      request.fields.addAll(fields);
      for (final entry in files.entries) {
        request.files.add(await http.MultipartFile.fromPath(entry.key, entry.value));
      }
      final streamed = await _client.send(request);
      return http.Response.fromStream(streamed);
    }, timeout: const Duration(seconds: 90));
  }

  /// Ambil isi file mentah (mis. gambar QRIS).
  Future<List<int>> getBytes(String path) async {
    try {
      final response = await _client
          .get(_uri(path, null), headers: _headers)
          .timeout(const Duration(seconds: 60));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _errorFrom(response);
      }
      return response.bodyBytes;
    } on SocketException {
      throw ApiException(_offline);
    } on TimeoutException {
      throw ApiException('Server tidak merespons. Coba lagi.');
    } on http.ClientException {
      throw ApiException(_offline);
    }
  }

  Future<Map<String, dynamic>> _run(
    Future<http.Response> Function() call, {
    Duration timeout = const Duration(seconds: 25),
  }) async {
    try {
      final response = await call().timeout(timeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return _decode(response);
      }
      throw _errorFrom(response);
    } on SocketException {
      throw ApiException(_offline);
    } on TimeoutException {
      throw ApiException('Server tidak merespons. Coba lagi.');
    } on http.ClientException {
      throw ApiException(_offline);
    } on FormatException {
      throw ApiException('Respons server tidak valid.');
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.body.isEmpty) return {};
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is Map<String, dynamic>) return decoded;
    return {'data': decoded};
  }

  ApiException _errorFrom(http.Response response) {
    var message = 'Terjadi kesalahan (${response.statusCode}).';
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map) {
        final errors = decoded['errors'];
        if (errors is Map && errors.isNotEmpty) {
          final first = errors.values.first;
          message = first is List && first.isNotEmpty ? '${first.first}' : '$first';
        } else if (decoded['message'] is String &&
            (decoded['message'] as String).isNotEmpty) {
          message = decoded['message'] as String;
        }
      }
    } catch (_) {
      // Isi bukan JSON; pakai pesan bawaan.
    }
    if (response.statusCode == 401 && token != null) {
      onUnauthorized?.call();
    }
    return ApiException(message, response.statusCode);
  }
}
