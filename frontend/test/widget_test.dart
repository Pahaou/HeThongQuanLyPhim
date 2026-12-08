import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quan_ly_phim/api.dart';
import 'package:quan_ly_phim/main.dart';

void main() {
  testWidgets('người dùng chỉ xem, admin thêm, sửa và xóa phim', (tester) async {
    Movie movie(int id, String title, String genre) => {
      'id': id, 'title': title, 'genre': genre, 'year': 2024, 'duration': 100,
      'director': '', 'description': '', 'poster_url': '',
    };
    final movies = [movie(1, 'Mai', 'Tình cảm'), movie(2, 'Hai Phượng', 'Hành động')];
    client = MockClient((request) async {
      Object? result = movies;
      if (request.url.path == '/logout') return http.Response('', 204);
      if (request.url.path == '/login') {
        final name = (jsonDecode(request.body) as Map)['username'];
        result = {'token': name, 'username': name, 'role': name == 'admin' ? 'admin' : 'user'};
      } else if (request.headers['Authorization'] == null) {
        return http.Response('{"error":"401"}', 401);
      } else if (request.method == 'POST') {
        movies.add(result = {'id': 3, ...jsonDecode(request.body) as Movie});
      } else if (request.method == 'PUT') {
        movies[2] = result = {'id': 3, ...jsonDecode(request.body) as Movie};
      } else if (request.method == 'DELETE') {
        movies.removeWhere((m) => request.url.path == '/movies/${m['id']}');
        return http.Response('', 204);
      }
      return http.Response.bytes(utf8.encode(jsonEncode(result)), 200);
    });
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> login(String name) async {
      await tester.enterText(find.widgetWithText(TextField, 'Tên đăng nhập'), name);
      await tester.enterText(find.widgetWithText(TextField, 'Mật khẩu'), 'matkhau123');
      await tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    }

    await tester.pumpWidget(const MovieApp());
    await login('khach');
    expect(find.text('Thêm phim'), findsNothing);
    await tap(find.text('Mai'));
    expect(find.byTooltip('Sửa phim'), findsNothing);
    expect(find.byTooltip('Xóa phim'), findsNothing);
    await tap(find.byType(BackButton));
    await tap(find.byTooltip('Đăng xuất'));

    await login('admin');
    await tap(find.widgetWithText(ChoiceChip, 'Hành động'));
    expect(find.text('Hai Phượng'), findsOneWidget);
    expect(find.text('Mai'), findsNothing);
    await tap(find.widgetWithText(ChoiceChip, 'Tất cả'));

    await tap(find.text('Thêm phim'));
    await tap(find.text('Lưu'));
    expect(find.text('Không được để trống'), findsNWidgets(2));
    expect(movies, hasLength(2));
    for (final (label, value) in [
      ('Tên phim *', 'Bố Già'), ('Thể loại *', 'Gia đình'),
      ('Năm phát hành *', '2021'), ('Thời lượng (phút) *', '128'),
    ]) {
      await tester.enterText(find.widgetWithText(TextFormField, label), value);
    }
    await tap(find.text('Lưu'));
    expect(movies.last['year'], 2021);

    await tap(find.text('Bố Già'));
    await tap(find.byTooltip('Sửa phim'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Tên phim *'), 'Bố Già 2');
    await tap(find.text('Lưu'));
    expect(find.text('Bố Già 2'), findsOneWidget);

    await tap(find.byTooltip('Xóa phim'));
    await tap(find.text('Hủy'));
    expect(movies, hasLength(3));
    await tap(find.byTooltip('Xóa phim'));
    await tap(find.text('Xóa'));
    expect(movies, hasLength(2));
    expect(find.text('Bố Già 2'), findsNothing);
  });
}
