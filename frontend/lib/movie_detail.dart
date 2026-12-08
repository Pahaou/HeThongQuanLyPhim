import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'movie_form.dart';
import 'poster.dart';

class MovieDetailPage extends StatefulWidget {
  const MovieDetailPage(this.movie, {super.key});

  final Movie movie;

  @override
  State<MovieDetailPage> createState() => _MovieDetailPageState();
}

class _MovieDetailPageState extends State<MovieDetailPage> {
  late Movie _movie = widget.movie;

  Future<void> _edit() async {
    final saved = await Navigator.push(
      context,
      MaterialPageRoute<Movie>(builder: (_) => MovieFormPage(movie: _movie)),
    );
    if (saved != null && mounted) setState(() => _movie = saved);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa phim?'),
        content: Text('"${_movie['title']}" sẽ bị xóa vĩnh viễn.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xóa')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await deleteMovie(_movie['id']);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final director = _movie['director'] as String;
    final description = _movie['description'] as String;
    return Scaffold(
      appBar: AppBar(
        actions: [
          if (isAdmin) ...[
            IconButton(onPressed: _edit, tooltip: 'Sửa phim', icon: const Icon(Icons.edit_outlined)),
            IconButton(onPressed: _delete, tooltip: 'Xóa phim', icon: const Icon(Icons.delete_outline)),
          ],
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(child: SizedBox(width: 220, height: 320, child: Poster(_movie))),
              const SizedBox(height: 24),
              Text(_movie['title'], style: text.headlineMedium),
              const SizedBox(height: 8),
              Text('${_movie['year']} · ${_movie['genre']} · ${_movie['duration']} phút'),
              if (director.isNotEmpty) Text('Đạo diễn: $director'),
              const SizedBox(height: 16),
              Text(description.isEmpty ? 'Chưa có mô tả' : description, style: text.bodyLarge),
            ],
          ),
        ),
      ),
    );
  }
}
