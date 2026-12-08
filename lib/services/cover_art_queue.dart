// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
//
// CoverArtQueue — MusicBrainz Picard cover-art provider queue +
// image list, re-implemented in Dart from the behavioral spec.
//
// Picard (GPL-2.0-or-later, metabrainz/picard, master `5bbe08a`,
// release 3.0.6), behavior read from:
//   picard/coverart/__init__.py — CoverArt queue, `_all_images_satisfied`
//     short-circuit, `_requeue` provider walk, the skip-type-less-images
//     rule once a front image is found, `_handle_queued_image` dispatch;
//   picard/coverart/providers/caa.py — the CAA thumbnail ladder
//     (250 / 500 / 1200 / full), `caa_url_fallback_list()`, and
//     `caa_image_types_accepted()` (exclude wins);
//   picard/coverart/providers/local.py — local-file provider, filename
//     to image-type mapping;
//   picard/util/imagelist.py — ImageList: `get_front_image()`,
//     `to_be_saved_to_tags()`, `to_be_saved_to_files()` (incl. the
//     higher-quality-previous-image rescue), `should_remove_images_from_tags()`,
//     `strip_front_images()`, `get_types_dict()` (biggest per type-set);
//   picard/const/defaults.py — DEFAULT_CAA_IMAGE_SIZE 500,
//     DEFAULT_COVER_MIN_SIZE 250, DEFAULT_COVER_MAX_SIZE 1000.
//
// No Picard source is pasted here: every function below is a fresh Dart
// implementation of the documented behavior. Tagger is GPLv3; Picard's
// "or later" clause makes this behavior-level port compatible — see
// LICENSES.md section 2 (Picard row).
//
// Tagger deltas (deliberate, not omissions):
// - Pure selection, no I/O: providers yield image *descriptors*; no
//   network fetch, no file read, no download driver lives in this
//   module. Fetching stays with the caller (the spider for CAA, the
//   native extractor for embedded art) and with the future
//   ThumbnailRepository leg (Stream B, audit #4 T3-MAJ1) for caching.
// - Provider order mirrors the fallback the GhostBrain knowledge base
//   already documents for the player: embedded art first, then the
//   OS extractor, then cover.jpg / folder.jpg beside the song, then
//   CAA. Only the embedded, local-file and CAA providers exist here;
//   the OS-extractor leg is a native call and plugs in as a provider
//   later without changing the queue.
// - CAA ladder tops at 1200 (Picard pitfall 16: defaults say max 1000
//   but the ladder offers 1200 and full size). Default desired size
//   stays 500, Picard's default. Full size is a separate opt-in
//   candidate, never part of the fallback ladder — Picard's
//   `caa_url_fallback_list()` skips the -1 (full-size) entry.
// - Sentinel is find-only v1: nothing here writes tags or files. The
//   image list only decides what *would* be saved, so a caller can
//   report MISSING_ARTWORK vs NO_ARTWORK_SOURCE honestly.

/// Where a cover-art image came from.
enum CoverArtSource { embedded, local, caa }

/// One cover-art candidate: a descriptor, not bytes. The queue orders
/// and filters descriptors; the caller resolves bytes for the winner.
class CoverArtImage {
  /// Image types, lowercased (e.g. `{'front'}`, `{'back'}`,
  /// `{'front', 'booklet'}`). Empty means the type is unknown.
  final Set<String> types;

  /// Pixel dimensions. 0 means unknown (e.g. a CAA full-size URL whose
  /// dimensions are not known until download).
  final int width;
  final int height;

  /// Byte length when known, 0 when unknown.
  final int dataLength;

  /// MIME type when known, '' otherwise.
  final String mimeType;

  final CoverArtSource source;

  /// File path (local provider) or URL (CAA provider), null for
  /// already-loaded embedded art.
  final String? location;

  /// Content identity for dedup / previous-image comparison (Picard's
  /// `datahash`). Null when the bytes were never loaded.
  final String? dataHash;

  CoverArtImage({
    required Iterable<String> types,
    this.width = 0,
    this.height = 0,
    this.dataLength = 0,
    this.mimeType = '',
    required this.source,
    this.location,
    this.dataHash,
  }) : types = Set.unmodifiable({for (final t in types) t.toLowerCase()});

  /// True when this image carries the front type.
  bool isFrontImage() => types.contains('front');

  /// True when the image carries any type at all. Picard skips
  /// type-less images once a front image is already found.
  bool get supportTypes => types.isNotEmpty;

  /// Sorted types, for use as a map key (Picard's `normalized_types()`).
  List<String> normalizedTypes() {
    final sorted = types.toList()..sort();
    return sorted;
  }

  /// Map key for [normalizedTypes].
  String get typesKey => normalizedTypes().join(',');
}

/// CAA thumbnail ladder (Picard `_CAA_THUMBNAIL_SIZE_MAP`): width to
/// thumbnail name. -1 is full size, which is never part of the
/// fallback ladder.
const Map<int, String> caaThumbnailSizeMap = {
  250: '250',
  500: '500',
  1200: '1200',
  -1: 'full',
};

/// Aliases the CAA JSON uses for two ladder rungs.
const Map<String, String> _caaThumbnailAliases = {
  '500': 'large',
  '250': 'small',
};

/// One entry of a CAA fallback list: a thumbnail URL and its width.
typedef CaaThumbnail = ({String url, int width});

/// List of thumbnail URLs equal to or smaller than [desiredSize], in
/// size-decreasing order (Picard `caa_url_fallback_list()`). [thumbnails]
/// maps thumbnail names ('250', '500', '1200', plus the 'small'/'large'
/// aliases) to URLs. Full size is never listed: it is a separate
/// candidate, not a fallback rung. Returns an empty list when no rung
/// fits.
List<CaaThumbnail> caaUrlFallbackList(
  int desiredSize,
  Map<String, String> thumbnails,
) {
  final entries = caaThumbnailSizeMap.entries.toList().reversed;
  final out = <CaaThumbnail>[];
  for (final entry in entries) {
    final width = entry.key;
    if (width == -1 || width > desiredSize) continue;
    var url = thumbnails[entry.value];
    url ??= thumbnails[_caaThumbnailAliases[entry.value]];
    if (url != null) out.add((url: url, width: width));
  }
  return out;
}

/// Decide whether a CAA image should be used, from its types (Picard
/// `caa_image_types_accepted()`). Accepted only when it carries at
/// least one included type AND none of its types are excluded. The
/// exclude list always wins: an image carrying an excluded type is
/// never used, even if it also carries an included type. All inputs
/// are matched lowercased.
bool caaImageTypesAccepted(
  Iterable<String> imageTypes,
  Set<String> includedTypes,
  Set<String> excludedTypes,
) {
  final types = {for (final t in imageTypes) t.toLowerCase()};
  final included = {for (final t in includedTypes) t.toLowerCase()};
  final excluded = {for (final t in excludedTypes) t.toLowerCase()};
  return types.intersection(included).isNotEmpty &&
      types.intersection(excluded).isEmpty;
}

/// One cover-art provider in the queue (Picard `CoverArtProvider`).
/// A provider yields candidate descriptors in its own priority order;
/// the queue walks providers in registration order until satisfied.
abstract class CoverArtProvider {
  String get name;
  bool get enabled;

  /// Candidate images from this provider, best first. Pure: no I/O,
  /// no network — descriptors only.
  List<CoverArtImage> queueImages();
}

/// Art already embedded in the file's tags (Picard: the metadata
/// image, handled before any provider is consulted).
class EmbeddedCoverArtProvider implements CoverArtProvider {
  final CoverArtImage? embedded;

  EmbeddedCoverArtProvider(this.embedded);

  @override
  String get name => 'embedded';

  @override
  bool get enabled => embedded != null;

  @override
  List<CoverArtImage> queueImages() =>
      embedded == null ? const [] : [embedded!];
}

/// Sidecar image files beside the track (Picard
/// `CoverArtProviderLocal`). The caller resolves the candidate paths
/// from the track's directory; this provider only orders them and
/// maps filenames to image types.
class LocalCoverArtProvider implements CoverArtProvider {
  /// Candidate file paths in caller priority order.
  final List<String> candidatePaths;

  LocalCoverArtProvider(this.candidatePaths);

  @override
  String get name => 'local';

  @override
  bool get enabled => candidatePaths.isNotEmpty;

  /// Filename to image types (Picard local provider's `get_types`
  /// shape): front-ish names are front art, 'back' is back art,
  /// anything else is type-less.
  static Set<String> typesForFile(String path) {
    final base = path.split('/').last.toLowerCase();
    if (base.contains('back')) return const {'back'};
    if (base.contains('front') ||
        base.contains('cover') ||
        base.contains('folder') ||
        base.contains('album')) {
      return const {'front'};
    }
    return const {};
  }

  @override
  List<CoverArtImage> queueImages() => [
        for (final path in candidatePaths)
          CoverArtImage(
            types: typesForFile(path),
            source: CoverArtSource.local,
            location: path,
          ),
      ];
}

/// Cover Art Archive provider (Picard `CoverArtProviderCaa`). Yields
/// the CAA front-image fallback ladder for one release, biggest first,
/// as descriptors — the caller downloads the winner. [thumbnails] maps
/// CAA thumbnail names to URLs (from the CAA JSON); [imageTypes] are
/// the CAA image's types and are gated by [includedTypes] /
/// [excludedTypes] with exclude-wins. When [includeFullSize] is true
/// and [fullSizeUrl] is given, the full-size image is appended after
/// the ladder as a last resort.
class CaaCoverArtProvider implements CoverArtProvider {
  final String releaseId;
  final Map<String, String> thumbnails;
  final String? fullSizeUrl;
  final bool includeFullSize;
  final int desiredSize;
  final Set<String> imageTypes;
  final Set<String> includedTypes;
  final Set<String> excludedTypes;

  CaaCoverArtProvider({
    required this.releaseId,
    required this.thumbnails,
    this.fullSizeUrl,
    this.includeFullSize = false,
    this.desiredSize = CoverArtQueueSettings.defaultDesiredCaaSize,
    this.imageTypes = const {'front'},
    this.includedTypes = const {'front'},
    this.excludedTypes = const {},
  });

  @override
  String get name => 'caa';

  @override
  bool get enabled => releaseId.isNotEmpty;

  @override
  List<CoverArtImage> queueImages() {
    if (!caaImageTypesAccepted(imageTypes, includedTypes, excludedTypes)) {
      return const [];
    }
    final out = <CoverArtImage>[
      for (final thumb in caaUrlFallbackList(desiredSize, thumbnails))
        CoverArtImage(
          types: imageTypes,
          width: thumb.width,
          height: thumb.width,
          source: CoverArtSource.caa,
          location: thumb.url,
        ),
    ];
    if (includeFullSize && fullSizeUrl != null && fullSizeUrl!.isNotEmpty) {
      out.add(CoverArtImage(
        types: imageTypes,
        source: CoverArtSource.caa,
        location: fullSizeUrl,
      ));
    }
    return out;
  }
}

/// Queue settings (Picard `CoverArt` selection settings, Tagger
/// values). Only-one-front defaults follow Picard's embed/save-one
/// front options; Sentinel v1 saves nothing, so the save flags only
/// drive what the list *reports* as to-be-saved.
class CoverArtQueueSettings {
  static const int defaultDesiredCaaSize = 500;
  static const int defaultMinSize = 250;

  final bool saveImagesToTags;
  final bool saveImagesToFiles;
  final bool embedOnlyOneFront;
  final bool saveOnlyOneFront;
  final bool removeImagesFromTags;
  final int minWidth;
  final int minHeight;
  final int desiredCaaSize;

  const CoverArtQueueSettings({
    this.saveImagesToTags = true,
    this.saveImagesToFiles = false,
    this.embedOnlyOneFront = true,
    this.saveOnlyOneFront = true,
    this.removeImagesFromTags = false,
    this.minWidth = defaultMinSize,
    this.minHeight = defaultMinSize,
    this.desiredCaaSize = defaultDesiredCaaSize,
  });
}

/// The provider queue (Picard `CoverArt`): walks providers in order,
/// collects candidates into an image list, and stops asking providers
/// once every image need is satisfied.
class CoverArtQueue {
  final List<CoverArtProvider> providers;
  final CoverArtQueueSettings settings;

  bool _frontImageFound = false;

  CoverArtQueue({
    required this.providers,
    this.settings = const CoverArtQueueSettings(),
  });

  /// True once a front image has been collected.
  bool get frontImageFound => _frontImageFound;

  /// Whether all configured image needs are met (Picard
  /// `_all_images_satisfied()`): a front image is found and neither
  /// tags nor files still need more than one front image.
  bool allImagesSatisfied() {
    if (!_frontImageFound) return false;
    final needMoreForTags =
        settings.saveImagesToTags && !settings.embedOnlyOneFront;
    final needMoreForFiles =
        settings.saveImagesToFiles && !settings.saveOnlyOneFront;
    return !needMoreForTags && !needMoreForFiles;
  }

  /// Walk the providers and collect the image list. A candidate is
  /// skipped when it is type-less and a front image is already found
  /// (Picard `_start_queue`), or when its known dimensions fall below
  /// the configured minimum (Picard `filter_cover_by_size`). Unknown
  /// dimensions (0) always pass — they cannot be judged yet.
  CoverArtImageList collect() {
    _frontImageFound = false;
    final images = <CoverArtImage>[];
    for (final provider in providers) {
      if (allImagesSatisfied()) break;
      if (!provider.enabled) continue;
      for (final image in provider.queueImages()) {
        if (_frontImageFound && !image.supportTypes) continue;
        if (image.width > 0 && image.width < settings.minWidth) continue;
        if (image.height > 0 && image.height < settings.minHeight) continue;
        images.add(image);
        if (image.isFrontImage()) _frontImageFound = true;
        if (allImagesSatisfied()) break;
      }
    }
    return CoverArtImageList(images);
  }
}

/// The collected image list (Picard `ImageList`): what the queue
/// found, and what would be saved where under the queue settings.
class CoverArtImageList {
  final List<CoverArtImage> images;

  CoverArtImageList([List<CoverArtImage>? images])
      : images = List.unmodifiable(images ?? const []);

  int get length => images.length;
  bool get isEmpty => images.isEmpty;
  CoverArtImage operator [](int index) => images[index];

  /// First front image in the list, or null.
  CoverArtImage? getFrontImage() {
    for (final image in images) {
      if (image.isFrontImage()) return image;
    }
    return null;
  }

  /// Images that would be saved to tags under [settings]. When
  /// [previousImages] (the images currently embedded in a specific
  /// file) is given, per-file never-replace filtering applies: a
  /// candidate smaller in either dimension than the previous image
  /// of the same types is dropped. With only-one-front set, yields
  /// the first front image and stops.
  List<CoverArtImage> toBeSavedToTags({
    CoverArtQueueSettings settings = const CoverArtQueueSettings(),
    CoverArtImageList? previousImages,
  }) {
    if (!settings.saveImagesToTags) return const [];
    final prev = previousImages?.typesDict() ?? const {};
    final out = <CoverArtImage>[];
    for (final image in images) {
      if (!_keepsAgainstPrevious(image, prev)) continue;
      if (settings.embedOnlyOneFront) {
        if (image.isFrontImage()) {
          out.add(image);
          break;
        }
      } else {
        out.add(image);
      }
    }
    return out;
  }

  /// Images that would be saved as external files under [settings].
  /// With only-one-front set, yields only the first front image, and
  /// falls back to all images when no front image exists. When
  /// [previousImages] is given and tags are about to be cleared
  /// (`remove_images_from_tags`), a previous image bigger than its
  /// replacement here (or with no replacement at all) is kept instead,
  /// so higher-quality tagged art is saved to disk instead of being
  /// lost when it is removed from tags.
  List<CoverArtImage> toBeSavedToFiles({
    CoverArtQueueSettings settings = const CoverArtQueueSettings(),
    CoverArtImageList? previousImages,
  }) {
    if (!settings.saveImagesToFiles) return const [];
    List<CoverArtImage> exported;
    if (settings.saveOnlyOneFront) {
      final front = getFrontImage();
      exported = front != null ? [front] : List.of(images);
    } else {
      exported = List.of(images);
    }
    if (previousImages != null && settings.removeImagesFromTags) {
      final indexByType = <String, int>{
        for (var i = 0; i < exported.length; i++)
          exported[i].typesKey: i,
      };
      for (final prevImage in previousImages.images) {
        if (settings.saveOnlyOneFront && !prevImage.isFrontImage()) continue;
        final types = prevImage.typesKey;
        final index = indexByType[types];
        if (index == null) {
          indexByType[types] = exported.length;
          exported.add(prevImage);
        } else if (prevImage.width > exported[index].width ||
            prevImage.height > exported[index].height) {
          exported[index] = prevImage;
        }
      }
    }
    return exported;
  }

  /// Whether images embedded in tags should be removed: only true
  /// when explicitly requested AND this list actually has at least
  /// one image that will be saved to an external file, so cover art
  /// is never deleted without being kept somewhere else.
  bool shouldRemoveImagesFromTags({
    CoverArtQueueSettings settings = const CoverArtQueueSettings(),
    CoverArtImageList? previousImages,
  }) {
    if (!settings.removeImagesFromTags) return false;
    return toBeSavedToFiles(
      settings: settings,
      previousImages: previousImages,
    ).isNotEmpty;
  }

  /// A copy of this list with front images removed.
  CoverArtImageList stripFrontImages() => CoverArtImageList(
        [for (final image in images) if (!image.isFrontImage()) image],
      );

  /// Biggest image per type-set. A candidate only displaces the kept
  /// image when it is not smaller in either dimension.
  Map<String, CoverArtImage> typesDict() {
    final dict = <String, CoverArtImage>{};
    for (final image in images) {
      final key = image.typesKey;
      final previous = dict[key];
      if (previous == null) {
        dict[key] = image;
        continue;
      }
      if (image.width < previous.width || image.height < previous.height) {
        continue;
      }
      dict[key] = image;
    }
    return dict;
  }

  /// Per-file never-replace check: a candidate is kept unless a
  /// previous image of the same types is bigger in either dimension
  /// (Picard `filter_image_for_file` / `dont_replace_with_smaller`).
  /// Unknown dimensions (0) never block: an unmeasured candidate is
  /// kept, an unmeasured previous image does not veto.
  static bool _keepsAgainstPrevious(
    CoverArtImage image,
    Map<String, CoverArtImage> previousByType,
  ) {
    final previous = previousByType[image.typesKey];
    if (previous == null) return true;
    if (previous.width > 0 &&
        image.width > 0 &&
        image.width < previous.width) {
      return false;
    }
    if (previous.height > 0 &&
        image.height > 0 &&
        image.height < previous.height) {
      return false;
    }
    return true;
  }
}
