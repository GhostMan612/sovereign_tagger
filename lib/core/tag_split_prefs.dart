// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

class TagSplitPrefs {
  static const List<String> defaultArtistSeparators = [';', '/'];
  static const List<String> defaultComposerSeparators = [';', '/'];
  static const List<String> defaultGenreSeparators = [';', ',', '/'];
  static const List<String> defaultExceptions = ['AC/DC', '+/-'];

  final List<String> artistSeparators;
  final List<String> composerSeparators;
  final List<String> genreSeparators;
  final List<String> exceptions;

  const TagSplitPrefs({
    this.artistSeparators = defaultArtistSeparators,
    this.composerSeparators = defaultComposerSeparators,
    this.genreSeparators = defaultGenreSeparators,
    this.exceptions = defaultExceptions,
  });

  const TagSplitPrefs.defaults() : this();

  TagSplitPrefs copyWith({
    List<String>? artistSeparators,
    List<String>? composerSeparators,
    List<String>? genreSeparators,
    List<String>? exceptions,
  }) {
    return TagSplitPrefs(
      artistSeparators: artistSeparators ?? this.artistSeparators,
      composerSeparators: composerSeparators ?? this.composerSeparators,
      genreSeparators: genreSeparators ?? this.genreSeparators,
      exceptions: exceptions ?? this.exceptions,
    );
  }

  String get exceptionsStorage => exceptions.join(' | ');

  static List<String> parseExceptionsStorage(String stored) {
    return stored
        .split('|')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
  }

  static TagSplitPrefs fromStorage({
    String? artistSeparators,
    String? composerSeparators,
    String? genreSeparators,
    String? exceptions,
  }) {
    List<String> splitStored(String? stored, List<String> fallback) {
      if (stored == null) return fallback;
      final parts = parseExceptionsStorage(stored);
      return parts.isEmpty ? fallback : parts;
    }

    return TagSplitPrefs(
      artistSeparators: splitStored(artistSeparators, defaultArtistSeparators),
      composerSeparators:
          splitStored(composerSeparators, defaultComposerSeparators),
      genreSeparators: splitStored(genreSeparators, defaultGenreSeparators),
      exceptions: exceptions == null
          ? defaultExceptions
          : parseExceptionsStorage(exceptions),
    );
  }
}

class TagSplitter {
  static List<String> split(
    String value,
    List<String> separators, [
    List<String> exceptions = const [],
  ]) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return const [];
    if (separators.isEmpty) return [trimmed];
    var guarded = trimmed;
    final guard = <String, String>{};
    var guardIndex = 0;
    for (final exception in exceptions) {
      final trimmedException = exception.trim();
      if (trimmedException.isEmpty) continue;
      final pattern =
          RegExp(RegExp.escape(trimmedException), caseSensitive: false);
      guarded = guarded.replaceAllMapped(pattern, (match) {
        final token = '\u0000${guardIndex++}\u0000';
        guard[token] = match.group(0)!;
        return token;
      });
    }
    final separatorPattern = RegExp(
      separators.map(RegExp.escape).join('|'),
    );
    final parts = guarded
        .split(separatorPattern)
        .map((part) {
          var restored = part;
          guard.forEach((token, original) {
            restored = restored.replaceAll(token, original);
          });
          return restored.trim();
        })
        .where((part) => part.isNotEmpty)
        .toList(growable: false);
    return parts;
  }

  static List<String> splitArtists(
    String value, [
    TagSplitPrefs prefs = const TagSplitPrefs.defaults(),
  ]) {
    return split(value, prefs.artistSeparators, prefs.exceptions);
  }

  static List<String> splitComposers(
    String value, [
    TagSplitPrefs prefs = const TagSplitPrefs.defaults(),
  ]) {
    return split(value, prefs.composerSeparators, prefs.exceptions);
  }

  static List<String> splitGenres(
    String value, [
    TagSplitPrefs prefs = const TagSplitPrefs.defaults(),
  ]) {
    return split(value, prefs.genreSeparators, prefs.exceptions);
  }
}
