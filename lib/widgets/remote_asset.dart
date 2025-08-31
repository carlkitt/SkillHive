import 'package:flutter/material.dart';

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
      return Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        errorBuilder:
            (_, __, ___) =>
                Image.asset(src, width: width, height: height, fit: fit),
      );
    }

    // Otherwise assume it's a packaged asset
    return Image.asset(src, width: width, height: height, fit: fit);
  }
}
