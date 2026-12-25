import 'package:flutter/material.dart';

/// A book cover. Shows [coverUrl] when there is one, and the placeholder while
/// it loads, when it fails, or when the book has no cover.
class BookCoverPlaceholder extends StatelessWidget {
  const BookCoverPlaceholder({
    required this.title,
    this.coverUrl = '',
    this.width = 56,
    this.height = 80,
    super.key,
  });

  final String title;
  final String coverUrl;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final url = coverUrl.trim();
    final fallback = _CoverFallback(width: width, height: height);

    return Semantics(
      label: 'Book cover for $title',
      child: url.isEmpty
          ? fallback
          : ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                url,
                width: width,
                height: height,
                fit: BoxFit.cover,
                // Decode at display size, not at full resolution.
                cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                    .round(),
                gaplessPlayback: true,
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : fallback,
                errorBuilder: (_, _, _) => fallback,
              ),
            ),
    );
  }
}

class _CoverFallback extends StatelessWidget {
  const _CoverFallback({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Icon(Icons.menu_book_outlined, color: colors.onSurfaceVariant),
    );
  }
}
