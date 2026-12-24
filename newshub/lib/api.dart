import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

typedef Json = Map<String, dynamic>;
int number(Object? x) => int.tryParse('$x') ?? 0;
String str(Object? x) => x?.toString() ?? '';

/// Mengekstrak daftar URL gambar dari objek artikel (mendukung multi-gambar & fallback image_url).
List<String> imageList(Json? article) {
  if (article == null) return const [];
  final raw = article['images'];
  if (raw is List) {
    final list = raw
        .map((e) => str(e).trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (list.isNotEmpty) return list;
  }
  final single = str(article['image_url']).trim();
  return single.isEmpty ? const [] : [single];
}

/// Menghitung estimasi waktu baca artikel dalam menit (~180 kata/menit, minimal 1 menit).
int readingMinutes(String content) {
  final trimmed = content.trim();
  if (trimmed.isEmpty) return 1;
  final words = trimmed.split(RegExp(r'\s+')).length;
  final mins = (words / 180).ceil();
  return mins < 1 ? 1 : mins;
}

class Api {
  static const base = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://localhost:8000/newshub_api/index.php',
  );
  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';

  String? token;
  Json? user;
  String get role => str(user?['role']);
  bool get member => role == 'member';
  bool get admin => role == 'admin';

  Future<void> _persistSession() async {
    final prefs = await SharedPreferences.getInstance();
    if (token != null && user != null) {
      await prefs.setString(_tokenKey, token!);
      await prefs.setString(_userKey, jsonEncode(user));
    } else {
      await prefs.remove(_tokenKey);
      await prefs.remove(_userKey);
    }
  }

  /// Memulihkan sesi login terakhir secara otomatis saat aplikasi dibuka.
  Future<void> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final savedToken = prefs.getString(_tokenKey);
    final savedUser = prefs.getString(_userKey);
    if (savedToken == null || savedToken.isEmpty) return;

    token = savedToken;
    if (savedUser != null && savedUser.isNotEmpty) {
      try {
        final decoded = jsonDecode(savedUser);
        if (decoded is Map) {
          user = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    try {
      final r = await request('GET', 'profile');
      user = Map<String, dynamic>.from(r['data'] as Map);
      await _persistSession();
    } catch (e) {
      if ('$e'.contains('HTTP 401')) {
        token = null;
        user = null;
        await _persistSession();
      }
    }
  }

  Future<Json> request(
    String method,
    String action, {
    int? id,
    Json? body,
    Map<String, String>? params,
  }) async {
    final uri = Uri.parse(base).replace(
      queryParameters: {
        'action': action,
        if (id != null) 'id': '$id',
        ...?params,
      },
    );
    final req = http.Request(method, uri);
    req.headers['Content-Type'] = 'application/json';
    if (token != null) req.headers['X-Auth-Token'] = token!;
    if (body != null) req.body = jsonEncode(body);
    final res = await (() async => http.Response.fromStream(
      await req.send(),
    ))().timeout(const Duration(seconds: 15));
    final dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      throw Exception('Respons bukan JSON. Periksa URL dan PHP.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Respons tidak valid');
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('HTTP ${res.statusCode}: ${decoded['message']}');
    }
    return decoded;
  }

  Future<List<Json>> list(
    String action, {
    int? id,
    Map<String, String>? params,
  }) async {
    final r = await request('GET', action, id: id, params: params);
    return (r['data'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<Json> detail(int id, {bool track = false}) async =>
      Map<String, dynamic>.from(
        (await request(
              'GET',
              'articles',
              id: id,
              params: track ? const {'track': '1'} : null,
            ))['data']
            as Map,
      );

  Future<void> login(String email, String password) async {
    final r = await request(
      'POST',
      'login',
      body: {'email': email, 'password': password},
    );
    user = Map<String, dynamic>.from(r['user'] as Map);
    token = r['token'] as String;
    await _persistSession();
  }

  Future<void> updateProfile(String name) async {
    final r = await request('PUT', 'profile', body: {'name': name});
    user = Map<String, dynamic>.from(r['data'] as Map);
    await _persistSession();
  }

  Future<void> register(String name, String email, String password) async {
    await request(
      'POST',
      'register',
      body: {'name': name, 'email': email, 'password': password},
    );
  }

  Future<void> logout() async {
    try {
      await request('POST', 'logout');
    } finally {
      token = null;
      user = null;
      await _persistSession();
    }
  }
}

final api = Api();
