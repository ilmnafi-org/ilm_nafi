import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// A single captured request from the app.
class FakeRequest {
  FakeRequest(this.method, this.uri, this.body);

  final String method;
  final Uri uri;
  final String body;

  String get path => uri.path;
  Map<String, String> get query => uri.queryParameters;

  Map<String, dynamic> get json {
    if (body.isEmpty) return const {};
    final decoded = jsonDecode(body);
    return decoded is Map<String, dynamic> ? decoded : const {};
  }
}

class FakeApiError implements Exception {
  FakeApiError(this.status, this.code, this.message);

  final int status;
  final String code;
  final String message;
}

typedef FakeHandler = Object? Function(FakeRequest request);

/// Routes every app HTTP request to the handler installed for the current test.
/// The [FakeHttpOverrides] instance is installed once per test file so the
/// singleton ApiClient's HttpClient always talks to the latest handler.
class FakeApi {
  static FakeHandler? handler;
  static final List<FakeRequest> requests = [];

  static void reset([FakeHandler? next]) {
    handler = next;
    requests.clear();
  }

  static void install() {
    HttpOverrides.global = FakeHttpOverrides();
  }
}

class FakeHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeHttpClient();
}

class _FakeHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async => _FakeRequest(method, url);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHeaders implements HttpHeaders {
  _FakeHeaders([Map<String, String>? initial]) : _values = {...?initial};

  final Map<String, String> _values;

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _values[name.toLowerCase()] = '$value';
  }

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {
    _values[name.toLowerCase()] = '$value';
  }

  @override
  String? value(String name) => _values[name.toLowerCase()];

  @override
  List<String>? operator [](String name) {
    final found = _values[name.toLowerCase()];
    return found == null ? null : [found];
  }

  @override
  void forEach(void Function(String name, List<String> values) action) {
    _values.forEach((key, value) => action(key, [value]));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeRequest implements HttpClientRequest {
  _FakeRequest(this.method, this.uri);

  @override
  final String method;

  @override
  final Uri uri;

  final _FakeHeaders _headers = _FakeHeaders();
  final BytesBuilder _body = BytesBuilder();

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  bool persistentConnection = true;

  @override
  int contentLength = -1;

  @override
  HttpHeaders get headers => _headers;

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await for (final chunk in stream) {
      _body.add(chunk);
    }
  }

  @override
  Future<HttpClientResponse> close() async {
    final request = FakeRequest(method, uri, utf8.decode(_body.takeBytes()));
    FakeApi.requests.add(request);
    final handler = FakeApi.handler;
    if (handler == null) {
      return _FakeResponse(404, {
        'success': false,
        'error': {'code': 'NOT_FOUND', 'message': 'No fake handler installed.'},
      });
    }
    try {
      final data = handler(request);
      return _FakeResponse(200, {'success': true, 'data': data});
    } on FakeApiError catch (error) {
      return _FakeResponse(error.status, {
        'success': false,
        'error': {'code': error.code, 'message': error.message},
      });
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeResponse extends Stream<List<int>> implements HttpClientResponse {
  _FakeResponse(this.statusCode, Object body) : _bytes = utf8.encode(jsonEncode(body));

  @override
  final int statusCode;
  final List<int> _bytes;

  @override
  int get contentLength => _bytes.length;

  @override
  HttpHeaders get headers => _FakeHeaders(const {'content-type': 'application/json; charset=utf-8'});

  @override
  String get reasonPhrase => statusCode == 200 ? 'OK' : 'Error';

  @override
  bool get isRedirect => false;

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  bool get persistentConnection => false;

  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) =>
      Stream<List<int>>.value(_bytes).listen(
        onData,
        onError: onError,
        onDone: onDone,
        cancelOnError: cancelOnError,
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
