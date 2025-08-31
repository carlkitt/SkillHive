import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Initialize dotenv for widget tests. Call this at test startup.
Future<void> ensureDotenv() async {
  // Force a deterministic test env so we don't pick up local developer .env
  dotenv.testLoad(fileInput: 'API_BASE_URL=');
}

/// Install a lightweight HttpOverrides that returns a 1x1 transparent PNG
/// for any network image requests. This prevents test failures from
/// blocked network calls in the test environment.
void installTestHttpOverrides() {
  final pngBase64 =
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR4nGNgYAAAAAMAASsJTYQAAAAASUVORK5CYII=';
  final bytes = base64.decode(pngBase64);
  HttpOverrides.global = _TestHttpOverrides(bytes);
}

class _TestHttpOverrides extends HttpOverrides {
  final Uint8List bytes;
  _TestHttpOverrides(this.bytes);

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _FakeHttpClient(bytes);
  }
}

class _FakeHttpClient implements HttpClient {
  final Uint8List bytes;
  bool _autoUncompress = true;
  _FakeHttpClient(this.bytes);

  @override
  set autoUncompress(bool value) {
    _autoUncompress = value;
  }

  @override
  bool get autoUncompress => _autoUncompress;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeRequest(bytes);

  // The rest of the HttpClient interface is not used in tests; provide
  // no-op implementations to satisfy the interface.
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRequest implements HttpClientRequest {
  final Uint8List bytes;
  _FakeRequest(this.bytes);

  @override
  Future<HttpClientResponse> close() async => _FakeResponse(bytes);

  // Minimal stubs
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeResponse extends Stream<List<int>> implements HttpClientResponse {
  final Uint8List bytes;
  _FakeResponse(this.bytes);

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    final controller = StreamController<List<int>>();
    // schedule sending the bytes
    Future.microtask(() {
      controller.add(bytes);
      controller.close();
    });
    return controller.stream.listen(
      onData as void Function(List<int>),
      onError: onError as void Function(Object)?,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  int get statusCode => 200;

  @override
  HttpHeaders get headers => _FakeHttpHeaders();

  @override
  int get contentLength => bytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  // Keep the implementation minimal: only members the tests rely on are
  // implemented above. Everything else falls back to noSuchMethod so the
  // fake can satisfy the HttpClientResponse interface without depending on
  // newer SDK types.

  // Unused members stubbed
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Minimal fake HttpHeaders implementation used in tests. Only provides
/// the members the analyzer requires; network consumers in tests won't use
/// header values so implementations return sensible defaults.
class _FakeHttpHeaders implements HttpHeaders {
  final Map<String, List<String>> _map = {};

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {
    final key = name.toLowerCase();
    _map.putIfAbsent(key, () => []).add(value.toString());
  }

  @override
  void clear() => _map.clear();

  @override
  void forEach(void Function(String name, List<String> values) action) {
    _map.forEach(action);
  }

  @override
  List<String>? operator [](String name) => _map[name.toLowerCase()];

  @override
  String? value(String name) => _map[name.toLowerCase()]?.first;

  @override
  void remove(String name, Object value) {
    final key = name.toLowerCase();
    _map[key]?.remove(value.toString());
    if (_map[key]?.isEmpty ?? false) _map.remove(key);
  }

  // Provide basic stubs for members not used in tests. Use noSuchMethod so
  // the analyzer won't complain about missing members if they are accessed.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
