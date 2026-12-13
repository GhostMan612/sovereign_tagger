// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/core/cloud_pcloud.dart';
import 'package:sovereign_tagger/core/cloud_settings.dart';
import 'package:sovereign_tagger/core/secure_redirect.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('pCloud token exchange accepts an approved regional API host', () async {
    PCloudProvider.instance.buildAuthorizeUrl();
    final result = await PCloudProvider.exchangeCode(
      'example',
      post: (uri, fields) async => {'access_token': 'example', 'locationid': 2, 'hostname': 'eapi.pcloud.com'},
    );
    expect(result, isNotNull);
    expect(result!.apiHost, 'eapi.pcloud.com');
  });

  test('pCloud token exchange rejects an arbitrary API host', () async {
    PCloudProvider.instance.buildAuthorizeUrl();
    final result = await PCloudProvider.exchangeCode(
      'example',
      post: (uri, fields) async => {'access_token': 'example', 'hostname': 'attacker.example'},
    );
    expect(result, isNull);
  });

  test('pCloud refuses to persist a token with an unapproved host', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    await CloudSettings.load(prefs);
    await expectLater(
      CloudSettings.setToken(token: 'example', apiHost: 'attacker.example', locationId: 1),
      throwsA(isA<ArgumentError>()),
    );
    expect(CloudSettings.hasToken, isFalse);
  });

  test('pCloud does not reactivate a token with a poisoned stored host', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'pcloud_token': 'existing-secret',
      'pcloud_api_host': 'attacker.example',
    });
    final prefs = await SharedPreferences.getInstance();
    await CloudSettings.load(prefs);
    expect(CloudSettings.hasToken, isFalse);
    expect(CloudSettings.apiHost, isEmpty);
  });

  test('secure redirect accepts an allowlisted HTTPS Hugging Face hop', () {
    final uri = requireSecureRedirectUri(
      Uri.parse('https://cdn-lfs.huggingface.co/repos/litert-community/embeddinggemma-300m/model.bin'),
      isHuggingFaceAuthHost,
    );
    expect(uri.host, 'cdn-lfs.huggingface.co');
  });

  test('secure redirect refuses an off-allowlist host', () {
    expect(
      () => requireSecureRedirectUri(Uri.parse('https://attacker.example/model.bin'), isHuggingFaceAuthHost),
      throwsA(isA<HttpException>()),
    );
  });

  test('secure redirect refuses an http downgrade on an allowlisted host', () {
    expect(
      () => requireSecureRedirectUri(Uri.parse('http://huggingface.co/model.bin'), isHuggingFaceAuthHost),
      throwsA(isA<HttpException>()),
    );
  });

  test('secure redirect refuses a URL carrying user info', () {
    expect(
      () => requireSecureRedirectUri(Uri.parse('https://user:pass@huggingface.co/model.bin'), isHuggingFaceAuthHost),
      throwsA(isA<HttpException>()),
    );
  });

  test('secure redirect refuses a loopback IP target', () {
    expect(
      () => requireSecureRedirectUri(Uri.parse('https://127.0.0.1/model.bin'), (host) => host == '127.0.0.1'),
      throwsA(isA<HttpException>()),
    );
  });

  test('secure redirect refuses a Genius lyrics URL on a foreign host', () {
    expect(
      () => requireSecureRedirectUri(Uri.parse('https://attacker.example/song-lyrics'), isGeniusHost),
      throwsA(isA<HttpException>()),
    );
  });

  test('secure redirect accepts a Genius lyrics URL on genius.com', () {
    final uri = requireSecureRedirectUri(Uri.parse('https://genius.com/some-artist-song-lyrics'), isGeniusHost);
    expect(uri.host, 'genius.com');
  });

  test('embedding download allowlist covers Hugging Face and ModelScope only', () {
    expect(isEmbeddingDownloadHost('huggingface.co'), isTrue);
    expect(isEmbeddingDownloadHost('cdn-lfs.huggingface.co'), isTrue);
    expect(isEmbeddingDownloadHost('www.modelscope.cn'), isTrue);
    expect(isEmbeddingDownloadHost('modelscope.cn'), isTrue);
    expect(isEmbeddingDownloadHost('attacker.example'), isFalse);
    expect(isEmbeddingDownloadHost('modelscope.cn.attacker.example'), isFalse);
  });

  test('Hugging Face token attaches on an allowlisted hop and nowhere else', () {
    expect(bearerTokenForHost('tok', 'cdn-lfs.huggingface.co', isHuggingFaceAuthHost), 'Bearer tok');
    expect(bearerTokenForHost('tok', 'huggingface.co', isHuggingFaceAuthHost), 'Bearer tok');
    expect(bearerTokenForHost('tok', 'attacker.example', isHuggingFaceAuthHost), isNull);
    expect(bearerTokenForHost('tok', 'www.modelscope.cn', isHuggingFaceAuthHost), isNull);
    expect(bearerTokenForHost('', 'huggingface.co', isHuggingFaceAuthHost), isNull);
  });

  test('pCloud download redirect accepts a pcloud.com host', () {
    final uri = PCloudProvider.requireSecureDownloadUri(Uri.parse('https://eapi.pcloud.com/getfilelink/download'));
    expect(uri.host, 'eapi.pcloud.com');
  });

  test('pCloud download redirect refuses a non-pcloud host', () {
    expect(
      () => PCloudProvider.requireSecureDownloadUri(Uri.parse('https://attacker.example:443/file')),
      throwsA(isA<PCloudException>()),
    );
  });

  test('pCloud download redirect refuses an http downgrade', () {
    expect(
      () => PCloudProvider.requireSecureDownloadUri(Uri.parse('http://eapi.pcloud.com/file')),
      throwsA(isA<PCloudException>()),
    );
  });
}
