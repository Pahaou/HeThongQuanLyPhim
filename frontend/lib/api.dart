import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

typedef Movie = Map<String, dynamic>;

http.Client client = http.Client();

// shortcut: chỉ giữ trong RAM nên tải lại trang là phải đăng nhập lại, lưu xuống máy khi cần ghi nhớ
final session = ValueNotifier<Map<String, dynamic>?>(null);

bool get isAdmin => session.value?['role'] == 'admin';

// Bản web do chính backend phục vụ; máy ảo Android gọi máy tính qua 10.0.2.2.
// Điện thoại cắm USB: flutter run --dart-define=API_URL=http://localhost:3001
const _apiUrl = String.fromEnvironment('API_URL');
final _base = Uri.parse(
  _apiUrl.isNotEmpty ? _apiUrl : (kIsWeb ? Uri.base.origin : 'http://10.0.2.2:3001'),
);

Future<dynamic> _send(String method, String path, {Movie? body, Map<String, String>? query}) async {
  final request = http.Request(method, _base.replace(path: path, queryParameters: query));
  final token = session.value?['token'];
  if (token != null) request.headers['Authorization'] = 'Bearer $token';
  if (body != null) {
    request.headers['Content-Type'] = 'application/json';
    request.body = jsonEncode(body);
  }
  final http.Response response;
  try {
    response = await http.Response.fromStream(
      await client.send(request),
    ).timeout(const Duration(seconds: 10));
  } on Exception {
    throw 'Không kết nối được máy chủ. Hãy kiểm tra backend đã chạy chưa.';
  }
  final data = response.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
  // Phiên hết hiệu lực (ví dụ server khởi động lại): quay về màn hình đăng nhập.
  if (response.statusCode == 401 && token != null && token == session.value?['token']) {
    session.value = null;
  }
  if (response.statusCode >= 400) throw data['error'] as String;
  return data;
}

Future<void> signIn(String username, String password, {required bool register}) async =>
    session.value = await _send(
      'POST',
      register ? '/register' : '/login',
      body: {'username': username, 'password': password},
    );

Future<void> signOut() async {
  try {
    await _send('POST', '/logout');
  } catch (_) {
    // Mất kết nối vẫn cho đăng xuất trên máy.
  }
  session.value = null;
}

Future<List<Movie>> fetchMovies(String q) async =>
    (await _send('GET', '/movies', query: {'q': q}) as List).cast<Movie>();

Future<Movie> saveMovie(Movie movie, {int? id}) async => id == null
    ? await _send('POST', '/movies', body: movie)
    : await _send('PUT', '/movies/$id', body: movie);

Future<void> deleteMovie(int id) => _send('DELETE', '/movies/$id');
