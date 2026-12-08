// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/embedding_model.dart';
import 'package:sovereign_tagger/core/model_download.dart';
import 'package:sovereign_tagger/core/whisper_model.dart';
import 'package:sovereign_tagger/core/whistle_model.dart';

class _FakeHttpHeaders implements HttpHeaders {
  final Map<String, List<String>> _values = <String, List<String>>{};

  @override
  bool chunkedTransferEncoding = false;

  @override
  int contentLength = -1;

  @override
  ContentType? contentType;

  @override
  DateTime? date;

  @override
  DateTime? expires;

  @override
  String? host;

  @override
  DateTime? ifModifiedSince;

  @override
  bool persistentConnection = true;

  @override
  int? port;

  @override
  List<String>? operator [](String name) => _values[name.toLowerCase()];

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {
    _values.putIfAbsent(name.toLowerCase(), () => <String>[]).add(value.toString());
  }

  @override
  void clear() => _values.clear();

  @override
  void forEach(void Function(String name, List<String> values) action) => _values.forEach(action);

  @override
  void noFolding(String name) {}

  @override
  void remove(String name, Object value) => _values[name.toLowerCase()]?.remove(value.toString());

  @override
  void removeAll(String name) => _values.remove(name.toLowerCase());

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _values[name.toLowerCase()] = <String>[value.toString()];
  }

  @override
  String? value(String name) {
    final values = _values[name.toLowerCase()];
    if (values == null || values.isEmpty) return null;
    return values.join(', ');
  }
}

class _FakeHttpClientRequest implements HttpClientRequest {
  _FakeHttpClientRequest(this._uri, this._response, {this.hangOnClose = false});

  final Uri _uri;
  final _FakeHttpClientResponse _response;
  final bool hangOnClose;
  final _FakeHttpHeaders _headers = _FakeHttpHeaders();

  @override
  bool bufferOutput = true;

  @override
  int contentLength = -1;

  @override
  Encoding encoding = utf8;

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  bool persistentConnection = true;

  @override
  void abort([Object? exception, StackTrace? stackTrace]) {}

  @override
  void add(List<int> data) {}

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<void> addStream(Stream<List<int>> stream) async {}

  @override
  Future<HttpClientResponse> close() {
    if (hangOnClose) return Completer<HttpClientResponse>().future;
    return Future<HttpClientResponse>.value(_response);
  }

  @override
  HttpConnectionInfo? get connectionInfo => null;

  @override
  List<Cookie> get cookies => const <Cookie>[];

  @override
  Future<HttpClientResponse> get done => Future<HttpClientResponse>.value(_response);

  @override
  Future<void> flush() async {}

  @override
  HttpHeaders get headers => _headers;

  @override
  String get method => 'GET';

  @override
  Uri get uri => _uri;

  @override
  void write(Object? object) {}

  @override
  void writeAll(Iterable<dynamic> objects, [String separator = '']) {}

  @override
  void writeCharCode(int charCode) {}

  @override
  void writeln([Object? object = '']) {}
}

class _FakeHttpClientResponse extends Stream<List<int>> implements HttpClientResponse {
  _FakeHttpClientResponse(this._totalBytes);

  final int _totalBytes;
  final StreamController<List<int>> _chunks = StreamController<List<int>>();
  final _FakeHttpHeaders _headers = _FakeHttpHeaders();

  void addChunk(List<int> chunk) => _chunks.add(chunk);

  void addStreamError(Object error) => _chunks.addError(error);

  Future<void> closeStream() => _chunks.close();

  @override
  X509Certificate? get certificate => null;

  @override
  HttpConnectionInfo? get connectionInfo => null;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  int get contentLength => _totalBytes;

  @override
  List<Cookie> get cookies => const <Cookie>[];

  @override
  Future<Socket> detachSocket() => throw UnimplementedError();

  @override
  HttpHeaders get headers => _headers;

  @override
  bool get isRedirect => false;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => _chunks.stream.listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  bool get persistentConnection => false;

  @override
  String get reasonPhrase => 'OK';

  @override
  Future<HttpClientResponse> redirect([String? method, Uri? url, bool? followLoops]) =>
      throw UnimplementedError();

  @override
  List<RedirectInfo> get redirects => const <RedirectInfo>[];

  @override
  final int statusCode = 200;
}

class _FakeHttpClient implements HttpClient {
  _FakeHttpClient(this._responseFactory, {this.hangOnClose = false});

  final _FakeHttpClientResponse Function() _responseFactory;
  final bool hangOnClose;
  final List<Uri> requestedUris = <Uri>[];
  bool closed = false;

  @override
  bool autoUncompress = false;

  @override
  Future<bool> Function(Uri url, String scheme, String? realm)? authenticate;

  @override
  Future<bool> Function(String host, int port, String scheme, String? realm)? authenticateProxy;

  @override
  bool Function(X509Certificate cert, String host, int port)? badCertificateCallback;

  @override
  Future<ConnectionTask<Socket>> Function(Uri url, String? proxyHost, int? proxyPort)?
      connectionFactory;

  @override
  Duration? connectionTimeout;

  @override
  String Function(Uri url)? findProxy;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  void Function(String line)? keyLog;

  @override
  int? maxConnectionsPerHost;

  @override
  String? userAgent;

  @override
  void addCredentials(Uri url, String realm, HttpClientCredentials credentials) =>
      throw UnimplementedError();

  @override
  void addProxyCredentials(String host, int port, String realm, HttpClientCredentials credentials) =>
      throw UnimplementedError();

  @override
  void close({bool force = false}) {
    closed = true;
  }

  @override
  Future<HttpClientRequest> delete(String host, int port, String path) =>
      throw UnimplementedError();

  @override
  Future<HttpClientRequest> deleteUrl(Uri url) => throw UnimplementedError();

  @override
  Future<HttpClientRequest> get(String host, int port, String path) =>
      throw UnimplementedError();

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    requestedUris.add(url);
    return _FakeHttpClientRequest(url, _responseFactory(), hangOnClose: hangOnClose);
  }

  @override
  Future<HttpClientRequest> head(String host, int port, String path) =>
      throw UnimplementedError();

  @override
  Future<HttpClientRequest> headUrl(Uri url) => throw UnimplementedError();

  @override
  Future<HttpClientRequest> open(String method, String host, int port, String path) =>
      throw UnimplementedError();

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) => throw UnimplementedError();

  @override
  Future<HttpClientRequest> patch(String host, int port, String path) =>
      throw UnimplementedError();

  @override
  Future<HttpClientRequest> patchUrl(Uri url) => throw UnimplementedError();

  @override
  Future<HttpClientRequest> post(String host, int port, String path) =>
      throw UnimplementedError();

  @override
  Future<HttpClientRequest> postUrl(Uri url) => throw UnimplementedError();

  @override
  Future<HttpClientRequest> put(String host, int port, String path) =>
      throw UnimplementedError();

  @override
  Future<HttpClientRequest> putUrl(Uri url) => throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');

  late Directory sandbox;

  setUp(() async {
    sandbox = Directory.systemTemp.createTempSync('model_download_timeout_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, (call) async {
      if (call.method == 'getApplicationSupportDirectory') return sandbox.path;
      throw StateError('Unexpected path-provider method ${call.method}');
    });
    ModelDownloadTimeouts.requestTimeoutForTest = const Duration(milliseconds: 100);
    ModelDownloadTimeouts.readTimeoutForTest = const Duration(milliseconds: 100);
  });

  tearDown(() async {
    WhisperModel.httpClientFactoryForTest = null;
    WhisperModel.expectedBytesForTest = null;
    WhisperModel.expectedSha256ForTest = null;
    WhistleModel.httpClientFactoryForTest = null;
    WhistleModel.expectedBytesForTest = null;
    WhistleModel.expectedSha256ForTest = null;
    EmbeddingModel.httpClientFactoryForTest = null;
    ModelDownloadTimeouts.requestTimeoutForTest = null;
    ModelDownloadTimeouts.readTimeoutForTest = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, null);
    if (await sandbox.exists()) await sandbox.delete(recursive: true);
  });

  test('stalled Whisper chunk stream aborts within the read timeout and keeps the partial file for resume', () async {
    final response = _FakeHttpClientResponse(4096);
    final client = _FakeHttpClient(() => response);
    WhisperModel.httpClientFactoryForTest = () => client;
    WhisperModel.expectedBytesForTest = 4096;
    WhisperModel.expectedSha256ForTest = '00';

    final target = File('${sandbox.path}/whisper_model/${WhisperModel.fileName}');
    final part = File('${target.path}.part');
    final stopwatch = Stopwatch()..start();
    await expectLater(
      WhisperModel.ensure(),
      throwsA(isA<HttpException>().having((e) => e.message, 'message', contains('stalled'))),
    );
    stopwatch.stop();
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 10)));
    expect(client.closed, isTrue);
    // R7 Range resume: a stalled download keeps the (empty) .part so a
    // later run can resume from it instead of restarting.
    expect(await part.exists(), isTrue);
    expect(await target.exists(), isFalse);
  });

  test('hung Whisper request phase aborts within the request timeout', () async {
    final response = _FakeHttpClientResponse(4096);
    final client = _FakeHttpClient(() => response, hangOnClose: true);
    WhisperModel.httpClientFactoryForTest = () => client;

    final stopwatch = Stopwatch()..start();
    await expectLater(
      WhisperModel.ensure(),
      throwsA(
        isA<HttpException>().having((e) => e.message, 'message', contains('request timed out')),
      ),
    );
    stopwatch.stop();
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 10)));
    expect(client.closed, isTrue);
    expect(client.requestedUris, <Uri>[Uri.parse(WhisperModel.downloadUrl)]);
  });

  test('Whisper download that errors mid-stream keeps the partial file for resume', () async {
    final fixture = List<int>.generate(4096, (i) => i % 251);
    final response = _FakeHttpClientResponse(fixture.length);
    final client = _FakeHttpClient(() => response);
    WhisperModel.httpClientFactoryForTest = () => client;
    WhisperModel.expectedBytesForTest = fixture.length;
    WhisperModel.expectedSha256ForTest = '00';

    final target = File('${sandbox.path}/whisper_model/${WhisperModel.fileName}');
    final part = File('${target.path}.part');
    final ensureFuture = WhisperModel.ensure();
    response.addChunk(fixture.sublist(0, 1024));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(await part.exists(), isTrue);
    response.addStreamError(const HttpException('connection reset'));
    await expectLater(ensureFuture, throwsA(isA<HttpException>()));
    // R7 Range resume: the failed download keeps the .part with the bytes
    // received so far (1024) so a later run can resume from it.
    expect(await part.exists(), isTrue);
    expect(await part.length(), 1024);
    expect(await target.exists(), isFalse);
  });

  test('stalled body stream aborts within the read timeout at the helper level', () async {
    final response = _FakeHttpClientResponse(4096);
    final stopwatch = Stopwatch()..start();
    await expectLater(
      ModelDownloadTimeouts.timedBody(response).toList(),
      throwsA(isA<HttpException>().having((e) => e.message, 'message', contains('stalled'))),
    );
    stopwatch.stop();
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 10)));
  });

  test('Whistle bundled install still works (network path skipped when asset ships)', () async {
    final target = File('${sandbox.path}/whistle_model/${WhistleModel.fileName}');
    final installed = await WhistleModel.ensure();
    expect(installed.path, target.path);
    expect(await target.exists(), isTrue);
    expect(await target.length(), WhistleModel.expectedBytes);
    expect(await WhistleModel.isReady(), isTrue);
  });

  test('stalled EmbeddingGemma download aborts on every mirror and leaves no partial', () async {
    final client = _FakeHttpClient(() => _FakeHttpClientResponse(4096));
    EmbeddingModel.httpClientFactoryForTest = () => client;

    final stopwatch = Stopwatch()..start();
    await expectLater(
      EmbeddingModel.download(),
      throwsA(isA<HttpException>().having((e) => e.message, 'message', contains('failed across all mirrors'))),
    );
    stopwatch.stop();
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 10)));
    expect(client.requestedUris.length, 3);
    final tokenizerTarget = File('${sandbox.path}/embedding_gemma/${EmbeddingModel.tokenizerFileName}');
    expect(await File('${tokenizerTarget.path}.part').exists(), isFalse);
    expect(await tokenizerTarget.exists(), isFalse);
  });
}
