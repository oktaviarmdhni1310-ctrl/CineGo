import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Poster renderer that understands bundled assets, network URLs and posters
/// uploaded from the admin gallery (stored as `data:image/...;base64,...`).
class Poster extends StatelessWidget {
  const Poster({
    super.key,
    required this.url,
    this.width = 82,
    this.height = 120,
    this.radius = 14,
  });

  final String url;
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: PosterImage(url: url),
      ),
    );
  }
}

/// Fills its parent with the poster artwork. Used for hero banners where the
/// size is decided by the surrounding layout.
class PosterImage extends StatelessWidget {
  const PosterImage({super.key, required this.url, this.fit = BoxFit.cover});

  final String url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final value = url.trim();
    if (value.isEmpty) return const _PosterFallback();

    if (value.startsWith('data:image')) {
      final bytes = _decodeDataUri(value);
      if (bytes == null) return const _PosterFallback();
      return Image.memory(
        bytes,
        fit: fit,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) => const _PosterFallback(),
      );
    }

    if (value.startsWith('assets/')) {
      return Image.asset(
        value,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => const _PosterFallback(),
      );
    }

    return Image.network(
      value,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => const _PosterFallback(),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const _PosterFallback(loading: true);
      },
    );
  }

  static Uint8List? _decodeDataUri(String value) {
    try {
      final comma = value.indexOf(',');
      if (comma < 0) return null;
      return base64Decode(value.substring(comma + 1));
    } catch (_) {
      return null;
    }
  }
}

class _PosterFallback extends StatelessWidget {
  const _PosterFallback({this.loading = false});

  final bool loading;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F2937), Color(0xFF111827)],
        ),
      ),
      child: Center(
        child: loading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 1.6,
                  color: Colors.white24,
                ),
              )
            : const Icon(Icons.movie_outlined, color: Colors.white24, size: 24),
      ),
    );
  }
}
