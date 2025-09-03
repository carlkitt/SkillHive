import 'package:flutter/material.dart';
import 'dart:io';

/// RemoteAsset widget: if [src] starts with 'assets/' it will request the image
/// from the backend at [backendBase]/<src>. Otherwise behavior falls back to
/// Image.network or Image.asset depending on string format.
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
    // Handle local file URIs or absolute paths
    if (src.startsWith('file://')) {
      try {
        final path = Uri.parse(src).toFilePath();
        return Image.file(File(path), width: width, height: height, fit: fit);
      } catch (_) {}
    }
    try {
      if (Platform.isWindows && (src.contains(':\\') || src.startsWith('C:'))) {
        return Image.file(File(src), width: width, height: height, fit: fit);
      }
    } catch (_) {}
    if (src.startsWith('http://') || src.startsWith('https://')) {
      return Image.network(
        src,
        width: width,
        height: height,
        fit: fit,
        errorBuilder:
            (_, __, ___) =>
                src.startsWith('assets/')
                    ? Image.asset(src, width: width, height: height, fit: fit)
                    : const SizedBox.shrink(),
      );
    }

    if (src.startsWith('assets/')) {
      // If backendBase is empty, just use packaged asset directly
      if (backendBase.isEmpty) {
        return Image.asset(src, width: width, height: height, fit: fit);
      }
      // Build backend URL for the asset
      final url =
          backendBase.endsWith('/') ? backendBase + src : '$backendBase/$src';
      // Debug log to assist runtime troubleshooting
      try {
        // ignore: avoid_print
        print('RemoteAsset: requesting $url (src=$src)');
      } catch (_) {}
      return Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) {
          try {
            // ignore: avoid_print
            print(
              'RemoteAsset: failed to load $url, falling back to packaged asset $src',
            );
          } catch (_) {}
          return Image.asset(src, width: width, height: height, fit: fit);
        },
      );
    }

    // Otherwise assume it's a packaged asset
    return Image.asset(src, width: width, height: height, fit: fit);
  }
}
