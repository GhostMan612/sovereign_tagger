class QualifiedPlayCounter {
  String? _countedPath;

  void loaded(String path) {
    if (_countedPath != path) _countedPath = null;
  }

  bool record({required String path, required Duration position, required bool playing}) {
    if (!playing || path.isEmpty || position <= const Duration(seconds: 30) || _countedPath == path) return false;
    _countedPath = path;
    return true;
  }
}
