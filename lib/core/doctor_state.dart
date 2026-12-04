// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

sealed class DoctorState {
  const DoctorState();
}

final class DoctorChecking extends DoctorState {
  const DoctorChecking();
}

final class DoctorReady extends DoctorState {
  const DoctorReady({
    required this.hits,
    required this.ytdlpVersion,
    required this.registrySize,
    required this.inventory,
    this.hint,
  });

  final List<Map<String, dynamic>> hits;
  final String ytdlpVersion;
  final int registrySize;
  final List<String> inventory;
  final String? hint;
}

final class DoctorFailed extends DoctorState {
  const DoctorFailed({required this.msg});

  final String msg;
}

enum DoctorPatchId {
  youtubeAndroidBlocked('youtube_android_blocked'),
  youtubeImpersonateRemoved('youtube_impersonate_removed'),
  youtube403Throttle('youtube_403_throttle'),
  spiderGenius429('spider_genius_429'),
  ytdlpOutdatedExtractor('ytdlp_outdated_extractor');

  const DoctorPatchId(this.value);

  final String value;

  static DoctorPatchId fromValue(String value) => values.firstWhere(
        (patchId) => patchId.value == value,
        orElse: () => throw ArgumentError.value(
          value,
          'patch_id',
          'Unknown Doctor registry patch_id',
        ),
      );

  String get label => switch (this) {
        youtubeAndroidBlocked => 'YouTube Android blocked',
        youtubeImpersonateRemoved => 'YouTube impersonate removed',
        youtube403Throttle => 'YouTube 403 throttle',
        spiderGenius429 => 'Spider Genius 429',
        ytdlpOutdatedExtractor => 'yt-dlp outdated extractor',
      };
}
