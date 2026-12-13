// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/embedding_model.dart';

void main() {
  test('every embedding download URL is pinned to an immutable revision', () {
    final urls = <String>[
      EmbeddingModel.modelDownloadUrl,
      EmbeddingModel.tokenizerDownloadUrl,
      ...EmbeddingModel.modelCandidateUrls,
      ...EmbeddingModel.tokenizerCandidateUrls,
    ];
    expect(urls, isNotEmpty);
    for (final url in urls) {
      expect(url, isNot(contains('resolve/main')), reason: url);
      expect(url, isNot(contains('resolve/master')), reason: url);
      expect(url, isNot(contains('Revision=master')), reason: url);
      expect(RegExp(r'[0-9a-f]{40}').hasMatch(url), isTrue, reason: url);
    }
  });
}
