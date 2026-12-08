import 'package:material_ui/material_ui.dart';

import 'api.dart';

class Poster extends StatelessWidget {
  const Poster(this.movie, {super.key});

  final Movie movie;

  @override
  Widget build(BuildContext context) {
    final hue = (movie['id'] as int) * 67 % 360;
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            HSLColor.fromAHSL(1, hue.toDouble(), .45, .38).toColor(),
            HSLColor.fromAHSL(1, hue.toDouble(), .5, .14).toColor(),
          ],
        ),
      ),
      child: const Center(child: Icon(Icons.movie_outlined, size: 56, color: Colors.white38)),
    );
    final url = movie['poster_url'] as String;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox.expand(
        child: url.isEmpty
            ? placeholder
            : Image.network(
                url,
                fit: BoxFit.cover,
                semanticLabel: 'Poster ${movie['title']}',
                // Nhiều trang ảnh chặn CORS trên web, khi đó hiển thị bằng thẻ <img>.
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}
