import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'login.dart';
import 'movie_detail.dart';
import 'movie_form.dart';
import 'poster.dart';

void main() => runApp(const MovieApp());

class MovieApp extends StatelessWidget {
  const MovieApp({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: session,
    builder: (_, account, _) => MaterialApp(
      // Đổi key để đóng mọi trang đang mở khi đăng nhập hoặc đăng xuất.
      key: ValueKey(account?['token']),
      title: 'Quản lý phim',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFF2B134),
          brightness: Brightness.dark,
        ),
      ),
      home: account == null ? const LoginPage() : const MovieListPage(),
    ),
  );
}

class MovieListPage extends StatefulWidget {
  const MovieListPage({super.key});

  @override
  State<MovieListPage> createState() => _MovieListPageState();
}

class _MovieListPageState extends State<MovieListPage> {
  List<Movie>? _movies;
  String? _error;
  String _query = '';
  String? _genre;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // Bỏ kết quả của lần tìm cũ nếu nó về sau lần tìm mới.
    final request = ++_request;
    List<Movie>? movies;
    String? error;
    try {
      movies = await fetchMovies(_query);
    } catch (e) {
      error = '$e';
    }
    if (!mounted || request != _request) return;
    setState(() {
      _movies = movies;
      _error = error;
    });
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final genres = {?_genre, ...?_movies?.map((m) => m['genre'] as String)}.toList()..sort();
    return Scaffold(
      appBar: AppBar(
        title: Text(isAdmin ? 'Quản lý phim' : 'Danh sách phim'),
        actions: [
          Text('${session.value?['username']} (${isAdmin ? 'Admin' : 'Người dùng'})'),
          const IconButton(onPressed: signOut, tooltip: 'Đăng xuất', icon: Icon(Icons.logout)),
        ],
      ),
      floatingActionButton: !isAdmin
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _open(const MovieFormPage()),
              icon: const Icon(Icons.add),
              label: const Text('Thêm phim'),
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Tìm theo tên phim',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                _query = value;
                _load();
              },
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final genre in [null, ...genres])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(genre ?? 'Tất cả'),
                      selected: _genre == genre,
                      onSelected: (_) => setState(() => _genre = genre),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(child: _buildMovies()),
        ],
      ),
    );
  }

  Widget _buildMovies() {
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('Thử lại')),
          ],
        ),
      );
    }
    if (_movies == null) return const Center(child: CircularProgressIndicator());
    final movies = _movies!.where((m) => _genre == null || m['genre'] == _genre).toList();
    if (movies.isEmpty) return const Center(child: Text('Không có phim nào'));
    final text = Theme.of(context).textTheme;
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        mainAxisExtent: 330,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: movies.length,
      itemBuilder: (context, i) {
        final movie = movies[i];
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _open(MovieDetailPage(movie)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Poster(movie)),
              const SizedBox(height: 8),
              Text(
                movie['title'],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleMedium,
              ),
              Text(
                '${movie['year']} · ${movie['genre']}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }
}
