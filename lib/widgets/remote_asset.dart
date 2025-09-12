import 'package:flutter/material.dart';
import 'dart:io';

/// RemoteAsset widget: If [src] refers to a packaged asset (e.g. 'assets/...')
/// we try to load it from the backend at [backendBase]/<src> (so backend can
/// serve updated assets). If backend loading fails we fall back to bundled
/// packaged asset. This widget also tolerates inputs that start with a leading
/// slash such as '/assets/...', which previously caused Image.asset to fail.
class RemoteAsset extends StatelessWidget {
  final String src;
  final double? width;
  final double? height;
  final BoxFit fit;
  final String backendBase;

  const RemoteAsset(
    this.src, {
    Key? key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.backendBase = 'http://localhost:3000',
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Normalize and preserve original for decisions
    final raw = src.trim();
    // assetKey is used when calling Image.asset (must not start with a '/').
    final assetKey = raw.replaceFirst(RegExp(r'^/+'), '');

    Widget fallbackWidget() {
      // If there's a valid packaged asset key, use it; otherwise show a neutral placeholder
      if (assetKey.isNotEmpty) {
        return Image.asset(assetKey, width: width, height: height, fit: fit);
      }
      // Neutral placeholder: a circular grey box with an icon, sized to requested dimensions
      final w = width ?? 48.0;
      final h = height ?? 48.0;
      return SizedBox(
        width: w,
        height: h,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.grey[300],
            shape: BoxShape.rectangle,
            borderRadius: BorderRadius.circular((w < h ? w : h) * 0.12),
          ),
          child: Center(
            child: Icon(
              Icons.broken_image,
              color: Colors.grey[700],
              size: (w < h ? w : h) * 0.5,
            ),
          ),
        ),
      );
    }

    // If src is empty, immediately return fallback to avoid Image.asset("") errors
    if (raw.isEmpty) {
      return fallbackWidget();
    }

    // Handle local file URIs like file:// and absolute Windows paths
    if (raw.startsWith('file://')) {
      try {
        final path = Uri.parse(raw).toFilePath();
        return Image.file(File(path), width: width, height: height, fit: fit);
      } catch (_) {}
    }
    try {
      if (Platform.isWindows && (raw.contains(':\\') || raw.startsWith('C:'))) {
        return Image.file(File(raw), width: width, height: height, fit: fit);
      }
    } catch (_) {}

    // Network URL (absolute)
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return Image.network(
        raw,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => fallbackWidget(),
      );
    }

    // If value looks like a packaged asset (starts with 'assets/' OR was '/assets/...')
    if (assetKey.startsWith('assets/')) {
      // If backendBase is empty, just use bundled asset
      if (backendBase.isEmpty) {
        return fallbackWidget();
      }

      // Build backend URL robustly. Normalize backendBase to ensure it has
      // a valid scheme (http:// or https://) and avoid accidentally
      // collapsing the '://' sequence when cleaning double slashes.
      final pathPart = raw.startsWith('/') ? raw : assetKey;
      String base = backendBase.trim();
      // Fix common misconfigurations like 'http:/host:port' -> 'http://host:port'
      if (base.startsWith('http:/') && !base.startsWith('http://')) {
        base = base.replaceFirst('http:/', 'http://');
      }
      if (base.startsWith('https:/') && !base.startsWith('https://')) {
        base = base.replaceFirst('https:/', 'https://');
      }
      // If still missing scheme, assume http
      if (!base.startsWith('http://') && !base.startsWith('https://')) {
        base = 'http://$base';
      }

      final cleanPath = pathPart.replaceFirst(RegExp(r'^/+'), '');
      String url;
      try {
        final baseUri = Uri.parse(base);
        final resolved = baseUri.resolve(cleanPath);
        url = resolved.toString();
      } catch (e) {
        // fallback to simple concatenation if Uri.parse fails
        url = base.endsWith('/') ? '$base$cleanPath' : '$base/$cleanPath';
      }

      // Debug log for troubleshooting
      // ignore: avoid_print
      print(
        'RemoteAsset: requesting $url (src=$src, backendBase=$backendBase)',
      );

      return Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) {
          // ignore: avoid_print
          print(
            'RemoteAsset: failed to load $url, falling back to packaged asset $assetKey',
          );
          return fallbackWidget();
        },
      );
    }

    // Otherwise assume it's a packaged asset identifier (without leading slash)
    return fallbackWidget();
  }
}
