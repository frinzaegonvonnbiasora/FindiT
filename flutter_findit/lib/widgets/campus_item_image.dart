import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';

/// Renders item photos reliably across Web and Android for network URLs,
/// bundled asset paths, and base64 Data URIs, with consistent loading and fallback states.
class CampusItemImage extends StatelessWidget {
  final String imageUrl;
  final BoxFit fit;
  final Widget fallback;
  final double? width;
  final double? height;

  const CampusItemImage({
    super.key,
    required this.imageUrl,
    required this.fallback,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  /// Cache decoded Uint8List instances by Data URI so MemoryImage retains the
  /// exact same object identity across rebuilds and push/pop transitions.
  static final Map<String, Uint8List> _decodedDataUriCache = <String, Uint8List>{};
  static const int _maxCachedDataUris = 30;

  static Uint8List? _tryDecodeDataUri(String uri) {
    if (!uri.startsWith('data:image/')) return null;
    final cached = _decodedDataUriCache[uri];
    if (cached != null) return cached;

    final commaIndex = uri.indexOf(',');
    if (commaIndex == -1 || commaIndex + 1 >= uri.length) return null;
    try {
      final bytes = base64Decode(uri.substring(commaIndex + 1));
      if (_decodedDataUriCache.length >= _maxCachedDataUris) {
        _decodedDataUriCache.remove(_decodedDataUriCache.keys.first);
      }
      _decodedDataUriCache[uri] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl.trim();
    if (trimmed.isEmpty) {
      return fallback;
    }

    if (trimmed.startsWith('assets/')) {
      return Image.asset(
        trimmed,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => fallback,
      );
    }

    if (trimmed.startsWith('data:image/')) {
      final bytes = _tryDecodeDataUri(trimmed);
      if (bytes == null || bytes.isEmpty) {
        return fallback;
      }
      return Image.memory(
        bytes,
        width: width,
        height: height,
        fit: fit,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => fallback,
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Image.network(
      trimmed,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => fallback,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          width: width,
          height: height,
          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFEFF4FF),
          child: const Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      },
    );
  }
}
