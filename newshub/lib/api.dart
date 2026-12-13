import 'dart:convert';

import 'package:http/http.dart' as http;

typedef Json = Map<String, dynamic>;
int number(Object? x) => int.tryParse('$x') ?? 0;
String str(Object? x) => x?.toString() ?? '';

class Api {
  static const base = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://localhost:8000/newshub_api/index.php',
  );
  String? token;
  Json? user;
  String get role => str(user?['role']);
  bool get member => role == 'member';
  bool get admin => role == 'admin';
  Future<Json> request(
    String method,
    String action, {
    int? id,
    Json? body,
  }) async {
    final uri = Uri.parse(
      base,
    ).replace(queryParameters: {'action': action, if (id != null) 'id': '$id'});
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
    if (decoded is! Map<String, dynamic>)
      throw Exception('Respons tidak valid');
    if (res.statusCode < 200 || res.statusCode >= 300)
      throw Exception('HTTP ${res.statusCode}: ${decoded['message']}');
    return decoded;
  }

  Future<List<Json>> list(String action, {int? id}) async {
    final r = await request('GET', action, id: id);
    return (r['data'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<Json> detail(int id) async => Map<String, dynamic>.from(
    (await request('GET', 'articles', id: id))['data'] as Map,
  );
  Future<void> login(String email, String password) async {
    final r = await request(
      'POST',
      'login',
      body: {'email': email, 'password': password},
    );
    user = Map<String, dynamic>.from(r['user'] as Map);
    token = r['token'] as String;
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
    }
  }
}

final api = Api();
