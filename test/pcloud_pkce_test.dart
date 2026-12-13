// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/cloud_pcloud.dart';
import 'package:sovereign_tagger/core/cloud_settings.dart';

void main() {
  test('authorize URL carries an S256 PKCE challenge, not a token flow', () {
    final params = PCloudProvider.instance.buildAuthorizeUrl().queryParameters;
    expect(params['response_type'], 'code');
    expect(params['code_challenge_method'], 'S256');
    expect(params['code_challenge'], matches(RegExp(r'^[A-Za-z0-9_-]{43}$')));
    expect(params['redirect_uri'], CloudSettings.redirectUri);
    expect(params.containsKey('access_token'), isFalse);
  });

  test('parses the code from query and fragment redirects', () {
    expect(PCloudProvider.parseAuthCode('sovereigntagger://pcloud/callback?code=abc'), 'abc');
    expect(PCloudProvider.parseAuthCode('sovereigntagger://pcloud/callback#code=def'), 'def');
    expect(PCloudProvider.parseAuthCode('sovereigntagger://other/callback?code=abc'), isNull);
    expect(PCloudProvider.parseAuthCode('sovereigntagger://pcloud/callback?error=denied'), isNull);
    expect(PCloudProvider.parseAuthCode('https://pcloud.com/callback?code=abc'), isNull);
  });

  test('exchanges the code with the stored verifier', () async {
    PCloudProvider.instance.buildAuthorizeUrl();
    Uri? seenUri;
    Map<String, String>? seenFields;
    final auth = await PCloudProvider.exchangeCode('the-code', post: (uri, fields) async {
      seenUri = uri;
      seenFields = fields;
      return {'access_token': 'tok', 'locationid': 2, 'hostname': CloudSettings.authorizeHostEu.replaceAll('e.', 'eapi.')};
    });
    expect(seenUri.toString(), 'https://api.pcloud.com/oauth2_token');
    expect(seenFields!['code'], 'the-code');
    expect(seenFields!['code_verifier'], isNotEmpty);
    expect(seenFields!['client_id'], CloudSettings.clientId);
    expect(auth!.token, 'tok');
    expect(auth.locationId, 2);
  });

  test('exchange without a stored verifier fails closed', () async {
    final auth = await PCloudProvider.exchangeCode('x', post: (uri, fields) async => {'access_token': 'tok'});
    expect(auth, isNull);
  });

  test('rejects an unapproved host in the token response', () async {
    PCloudProvider.instance.buildAuthorizeUrl();
    final auth = await PCloudProvider.exchangeCode('c', post: (uri, fields) async => {'access_token': 't', 'hostname': 'evil.example'});
    expect(auth, isNull);
  });
}
