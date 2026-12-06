// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/core/whisper_model.dart';
import 'package:sovereign_tagger/screens/settings_screen.dart';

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
  _FakeHttpClientRequest(this._uri, this._response);

  final Uri _uri;
  final _FakeHttpClientResponse _response;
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
  Future<HttpClientResponse> close() async => _response;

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
  int get statusCode => 200;
}

class _FakeHttpClient implements HttpClient {
  _FakeHttpClient(this._response);

  final _FakeHttpClientResponse _response;
  final List<Uri> requestedUris = <Uri>[];
  _FakeHttpClientRequest? request;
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
    request = _FakeHttpClientRequest(url, _response);
    return request!;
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

  const channel = MethodChannel('com.sovereign.tagger/ytdlp');
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  const secrets = MethodChannel('com.sovereign.tagger/secrets');

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secrets, (call) async => null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, (call) async {
      if (call.method == 'getApplicationSupportDirectory') return Directory.systemTemp.path;
      throw StateError('Unexpected path-provider method ${call.method}');
    });
  });

  tearDown(() {
    WhisperModel.httpClientFactoryForTest = null;
    WhisperModel.expectedBytesForTest = null;
    WhisperModel.expectedSha256ForTest = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secrets, null);
  });

  testWidgets('Settings shows the Whisper download entry when the model is absent', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getUpdaterStatus') {
        return jsonEncode(<String, dynamic>{
          'status': 'success',
          'bundled_version': '2026.10.26',
          'active_version': '2026.11.14',
          'active_source': 'overlay',
          'pending_version': null,
          'restart_required': false,
          'recovery_required': false,
        });
      }
      return null;
    });

    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('settings_whisper_action')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('> WHISPER OFFLINE FALLBACK [141 MB]'), findsOneWidget);
    expect(find.byKey(const ValueKey('settings_whisper_action')), findsOneWidget);
    expect(find.text('NOT INSTALLED'), findsOneWidget);
  });

  testWidgets('tapping DOWNLOAD WHISPER downloads the model and flips the entry to INSTALLED',
      (tester) async {
    final fixture = List<int>.generate(4096, (i) => i % 251);
    final fixtureSha = sha256.convert(fixture).toString();
    final chunks = <List<int>>[
      fixture.sublist(0, 1024),
      fixture.sublist(1024, 2048),
      fixture.sublist(2048, 3072),
      fixture.sublist(3072, 4096),
    ];
    final response = _FakeHttpClientResponse(fixture.length);
    final client = _FakeHttpClient(response);
    WhisperModel.httpClientFactoryForTest = () => client;
    WhisperModel.expectedBytesForTest = fixture.length;
    WhisperModel.expectedSha256ForTest = fixtureSha;

    final sandbox = Directory.systemTemp.createTempSync('whisper_download_test_');
    addTearDown(() async {
      if (await sandbox.exists()) await sandbox.delete(recursive: true);
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, (call) async {
      if (call.method == 'getApplicationSupportDirectory') return sandbox.path;
      throw StateError('Unexpected path-provider method ${call.method}');
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getUpdaterStatus') {
        return jsonEncode(<String, dynamic>{
          'status': 'success',
          'bundled_version': '2026.10.26',
          'active_version': '2026.11.14',
          'active_source': 'overlay',
          'pending_version': null,
          'restart_required': false,
          'recovery_required': false,
        });
      }
      return null;
    });

    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('settings_whisper_action')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('NOT INSTALLED'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('settings_whisper_action')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('settings_whisper_action')),
        matching: find.text('CANCEL DOWNLOAD'),
      ),
      findsOneWidget,
    );
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    for (var i = 0; i < 20 && client.requestedUris.isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
    }
    expect(client.requestedUris, <Uri>[Uri.parse(WhisperModel.downloadUrl)]);
    expect(
      client.request?.headers.value(HttpHeaders.userAgentHeader),
      'SovereignTagger/2.0',
    );

    response.addChunk(chunks[0]);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('> DOWNLOADING MODEL'), findsOneWidget);
    expect(
      tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value,
      0.25,
    );

    response.addChunk(chunks[1]);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value,
      0.5,
    );

    response.addChunk(chunks[2]);
    response.addChunk(chunks[3]);
    await response.closeStream();
    for (var i = 0; i < 20 && find.text('READY').evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('READY'), findsOneWidget);
    expect(find.text('> INSTALLED — OFFLINE FALLBACK READY'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('settings_whisper_action')),
        matching: find.text('VERIFY WHISPER MODEL'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('settings_whisper_action')),
        matching: find.text('DOWNLOAD WHISPER (~141 MB)'),
      ),
      findsNothing,
    );
    expect(find.text('NOT INSTALLED'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('> WHISPER MODEL READY — OFFLINE FALLBACK ENABLED'), findsOneWidget);
    expect(client.closed, isTrue);

    final installed = File('${sandbox.path}/whisper_model/${WhisperModel.fileName}');
    await tester.runAsync(() async {
      expect(await installed.exists(), isTrue);
      expect(await installed.length(), fixture.length);
      expect(await installed.readAsBytes(), fixture);
      expect(await File('${installed.path}.part').exists(), isFalse);
      expect(await WhisperModel.isReady(), isTrue);
    });
  });
}
