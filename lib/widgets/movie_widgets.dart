import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../data/models/movie.dart';

class PosterImage extends StatelessWidget {
  const PosterImage({super.key, required this.url, this.fit = BoxFit.cover});
  final String? url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(child: Icon(Icons.movie_outlined)),
    );
    final u = url;
    if (u == null) return placeholder;
    // Anh nam san trong app (assets/...) -> doc thang tu may, khong can mang.
    if (u.startsWith('assets/')) {
      return Image.asset(u, fit: fit, errorBuilder: (_, __, ___) => placeholder);
    }
    return CachedNetworkImage(
      imageUrl: u,
      fit: fit,
      placeholder: (_, __) => placeholder,
      errorWidget: (_, __, ___) => placeholder,
    );
  }
}

class MovieCard extends StatelessWidget {
  const MovieCard({super.key, required this.movie, required this.onTap});
  final Movie movie;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${movie.title}, điểm ${movie.voteAverage.toStringAsFixed(1)}',
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: PosterImage(url: movie.posterUrl)),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(movie.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.star, size: 16, color: Colors.amber),
                  const SizedBox(width: 4),
                  Text(movie.voteAverage.toStringAsFixed(1)),
                  const Spacer(),
                  Text(movie.year, style: Theme.of(context).textTheme.bodySmall),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.value, this.onChanged, this.size = 28});
  final double value;
  final ValueChanged<double>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 1; i <= 5; i++)
        IconButton(
          tooltip: '$i sao',
          iconSize: size,
          visualDensity: VisualDensity.compact,
          onPressed: onChanged == null
              ? null
              : () => onChanged!(value == i ? 0 : i.toDouble()),
          icon: Icon(value >= i ? Icons.star : Icons.star_border, color: Colors.amber),
        ),
    ]);
  }
}

/// Hang sao chi de xem (khong bam duoc), gon hon StarRating. Dung cho danh sach binh luan.
class StarsDisplay extends StatelessWidget {
  const StarsDisplay({super.key, required this.value, this.size = 16});
  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${value.toStringAsFixed(0)} trên 5 sao',
      child: ExcludeSemantics(
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 1; i <= 5; i++)
            Icon(value >= i ? Icons.star : Icons.star_border, size: size, color: Colors.amber),
        ]),
      ),
    );
  }
}

