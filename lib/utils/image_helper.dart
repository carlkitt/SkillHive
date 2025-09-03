import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform, File;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/widgets.dart';

/// Returns an ImageProvider for a profile value.
/// Handles full URLs, asset paths (containing 'assets/'), leading slashes and
/// replaces localhost with 10.0.2.2 on Android emulator.
ImageProvider<Object>? profileImageProvider(String? s) {
  if (s == null) return null;
  final v = s.toString().trim();
  if (v.isEmpty) return null;
  final lower = v.toLowerCase();
  if (lower == 'null' || lower == 'n/a') return null;

  // If it references a bundled asset path, serve it from the backend instead
  final assetIndex = v.indexOf('assets/');
  if (assetIndex != -1) {
    String base = dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000';
    try {
      if (!kIsWeb && Platform.isAndroid && base.contains('localhost')) {
        base = base.replaceFirst('localhost', '10.0.2.2');
      }
    } catch (_) {}
    final sep = base.endsWith('/') ? '' : '/';
    return NetworkImage('$base$sep${v.substring(assetIndex)}');
  }

  // Remote URL
  if (v.startsWith('http://') || v.startsWith('https://'))
    return NetworkImage(v);

  // file:// URIs -> local files
  if (v.startsWith('file://')) {
    try {
      final path = Uri.parse(v).toFilePath();
      if (!kIsWeb && File(path).existsSync()) return FileImage(File(path));
    } catch (_) {}
  }

  // Windows absolute paths or plain local paths
  try {
    if (!kIsWeb &&
        Platform.isWindows &&
        (v.contains(':\\') || v.startsWith('C:'))) {
      if (File(v).existsSync()) return FileImage(File(v));
    }
    if (!kIsWeb && v.startsWith('/') && File(v).existsSync()) {
      return FileImage(File(v));
    }
  } catch (_) {}

  if (v.startsWith('/')) {
    String base = dotenv.env['API_BASE_URL'] ?? '';
    try {
      if (!kIsWeb && Platform.isAndroid && base.contains('localhost')) {
        base = base.replaceFirst('localhost', '10.0.2.2');
      }
    } catch (_) {}
    final trimmedBase =
        base.endsWith('/') ? base.substring(0, base.length - 1) : base;
    return NetworkImage('$trimmedBase$v');
  }

  String base = dotenv.env['API_BASE_URL'] ?? '';
  try {
    if (!kIsWeb && Platform.isAndroid && base.contains('localhost')) {
      base = base.replaceFirst('localhost', '10.0.2.2');
    }
  } catch (_) {}
  final sep = base.endsWith('/') ? '' : '/';
  return NetworkImage('$base$sep$v');
}
