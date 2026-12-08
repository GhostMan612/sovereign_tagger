// CoverArtQueue tests — Picard P8 provider queue + image list.
// Covers the CAA thumbnail fallback ladder, the include/exclude type
// gate (exclude wins), the provider walk with the satisfied
// short-circuit and the skip-type-less-after-front rule, the size
// filter, and the ImageList save/remove/strip/type-dict rules.
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/services/cover_art_queue.dart';

final _embeddedFront500 = CoverArtImage(
  types: const {'front'},
  width: 500,
  height: 500,
  source: CoverArtSource.embedded,
);

final _front500 = CoverArtImage(
  types: const {'front'},
  width: 500,
  height: 500,
  source: CoverArtSource.caa,
  location: 'https://example.invalid/front-500',
);

final _front250 = CoverArtImage(
  types: const {'front'},
  width: 250,
  height: 250,
  source: CoverArtSource.caa,
  location: 'https://example.invalid/front-250',
);

final _back1200 = CoverArtImage(
  types: const {'back'},
  width: 1200,
  height: 1200,
  source: CoverArtSource.caa,
  location: 'https://example.invalid/back',
);

void main() {
  group('caaUrlFallbackList', () {
    const thumbs = {
      '250': 'https://example.invalid/t250',
      '500': 'https://example.invalid/t500',
      '1200': 'https://example.invalid/t1200',
    };

    test('desired 500 returns 500 then 250, never 1200 or full', () {
      final list = caaUrlFallbackList(500, thumbs);
      expect(list.map((t) => t.width).toList(), [500, 250]);
      expect(list.first.url, 'https://example.invalid/t500');
    });

    test('desired 1200 returns the whole ladder biggest first', () {
      expect(
        caaUrlFallbackList(1200, thumbs).map((t) => t.width).toList(),
        [1200, 500, 250],
      );
    });

    test('desired below the smallest rung returns empty', () {
      expect(caaUrlFallbackList(100, thumbs), isEmpty);
    });

    test('missing rungs are skipped, aliases resolve', () {
      final sparse = {
        'large': 'https://example.invalid/large',
        'small': 'https://example.invalid/small',
      };
      final list = caaUrlFallbackList(500, sparse);
      expect(list.map((t) => t.width).toList(), [500, 250]);
      expect(list.first.url, 'https://example.invalid/large');
    });

    test('desired 250 returns only the 250 rung', () {
      expect(
        caaUrlFallbackList(250, thumbs).map((t) => t.width).toList(),
        [250],
      );
    });
  });

  group('caaImageTypesAccepted', () {
    test('one included type and no excluded type is accepted', () {
      expect(
        caaImageTypesAccepted({'front'}, {'front'}, {}),
        isTrue,
      );
    });

    test('no included type is rejected', () {
      expect(
        caaImageTypesAccepted({'back'}, {'front'}, {}),
        isFalse,
      );
    });

    test('exclude wins over include', () {
      expect(
        caaImageTypesAccepted(
          {'front', 'booklet'},
          {'front'},
          {'booklet'},
        ),
        isFalse,
      );
    });

    test('matching is case-insensitive', () {
      expect(
        caaImageTypesAccepted({'Front'}, {'FRONT'}, {}),
        isTrue,
      );
    });
  });

  group('LocalCoverArtProvider.typesForFile', () {
    test('cover/folder/album/front names map to front', () {
      expect(LocalCoverArtProvider.typesForFile('/m/cover.jpg'), {'front'});
      expect(LocalCoverArtProvider.typesForFile('/m/folder.png'), {'front'});
      expect(LocalCoverArtProvider.typesForFile('/m/AlbumArt.jpg'), {'front'});
      expect(LocalCoverArtProvider.typesForFile('/m/front.jpeg'), {'front'});
    });

    test('back maps to back, other names are type-less', () {
      expect(LocalCoverArtProvider.typesForFile('/m/back.jpg'), {'back'});
      expect(LocalCoverArtProvider.typesForFile('/m/IMG_0042.jpg'), isEmpty);
    });
  });

  group('CaaCoverArtProvider', () {
    test('yields the fallback ladder as front descriptors', () {
      final provider = CaaCoverArtProvider(
        releaseId: 'rel-1',
        thumbnails: const {
          '250': 'https://example.invalid/t250',
          '500': 'https://example.invalid/t500',
          '1200': 'https://example.invalid/t1200',
        },
      );
      final images = provider.queueImages();
      expect(images.map((i) => i.width).toList(), [500, 250]);
      expect(images.every((i) => i.isFrontImage()), isTrue);
      expect(images.every((i) => i.source == CoverArtSource.caa), isTrue);
    });

    test('excluded image types yield nothing', () {
      final provider = CaaCoverArtProvider(
        releaseId: 'rel-1',
        thumbnails: const {'500': 'https://example.invalid/t500'},
        imageTypes: const {'front', 'booklet'},
        excludedTypes: const {'booklet'},
      );
      expect(provider.queueImages(), isEmpty);
    });

    test('full size is appended only when opted in', () {
      const thumbs = {'500': 'https://example.invalid/t500'};
      final without = CaaCoverArtProvider(
        releaseId: 'rel-1',
        thumbnails: thumbs,
        fullSizeUrl: 'https://example.invalid/full',
      );
      expect(without.queueImages(), hasLength(1));
      final withFull = CaaCoverArtProvider(
        releaseId: 'rel-1',
        thumbnails: thumbs,
        fullSizeUrl: 'https://example.invalid/full',
        includeFullSize: true,
      );
      final images = withFull.queueImages();
      expect(images, hasLength(2));
      expect(images.last.location, 'https://example.invalid/full');
      expect(images.last.width, 0);
    });

    test('empty release id disables the provider', () {
      final provider = CaaCoverArtProvider(
        releaseId: '',
        thumbnails: const {'500': 'https://example.invalid/t500'},
      );
      expect(provider.enabled, isFalse);
    });
  });

  group('CoverArtQueue.collect', () {
    test('embedded wins and the queue stops once satisfied', () {
      final queue = CoverArtQueue(providers: [
        EmbeddedCoverArtProvider(_embeddedFront500),
        LocalCoverArtProvider(const ['/m/cover.jpg']),
        CaaCoverArtProvider(
          releaseId: 'rel-1',
          thumbnails: const {'500': 'https://example.invalid/t500'},
        ),
      ]);
      final list = queue.collect();
      expect(list.length, 1);
      expect(list[0].source, CoverArtSource.embedded);
      expect(queue.frontImageFound, isTrue);
    });

    test('falls through providers until a front image is found', () {
      final queue = CoverArtQueue(providers: [
        EmbeddedCoverArtProvider(null),
        LocalCoverArtProvider(const ['/m/IMG_0042.jpg']),
        CaaCoverArtProvider(
          releaseId: 'rel-1',
          thumbnails: const {'500': 'https://example.invalid/t500'},
        ),
      ]);
      final list = queue.collect();
      expect(list.length, 2);
      expect(list[0].source, CoverArtSource.local);
      expect(list[1].source, CoverArtSource.caa);
      expect(list.getFrontImage(), list[1]);
    });

    test('type-less images are skipped once a front is found', () {
      final queue = CoverArtQueue(
        providers: [
          EmbeddedCoverArtProvider(_front500),
          LocalCoverArtProvider(const ['/m/IMG_0042.jpg']),
        ],
        settings: const CoverArtQueueSettings(embedOnlyOneFront: false),
      );
      final list = queue.collect();
      expect(list.length, 1);
    });

    test('images below the minimum size are filtered', () {
      final small = CoverArtImage(
        types: const {'front'},
        width: 120,
        height: 120,
        source: CoverArtSource.local,
        location: '/m/cover.jpg',
      );
      final queue = CoverArtQueue(providers: [
        EmbeddedCoverArtProvider(small),
      ]);
      expect(queue.collect(), isEmpty);
      expect(queue.frontImageFound, isFalse);
    });

    test('unknown dimensions pass the size filter', () {
      final unknown = CoverArtImage(
        types: const {'front'},
        source: CoverArtSource.caa,
        location: 'https://example.invalid/full',
      );
      final queue = CoverArtQueue(providers: [
        EmbeddedCoverArtProvider(unknown),
      ]);
      expect(queue.collect().length, 1);
    });

    test('keeps collecting when more than one front is wanted', () {
      final queue = CoverArtQueue(
        providers: [
          EmbeddedCoverArtProvider(_front500),
          CaaCoverArtProvider(
            releaseId: 'rel-1',
            thumbnails: const {'500': 'https://example.invalid/t500'},
          ),
        ],
        settings: const CoverArtQueueSettings(
          saveImagesToTags: true,
          embedOnlyOneFront: false,
        ),
      );
      final list = queue.collect();
      expect(list.length, 2);
      expect(queue.allImagesSatisfied(), isFalse);
    });

    test('disabled providers are skipped', () {
      final queue = CoverArtQueue(providers: [
        EmbeddedCoverArtProvider(null),
        CaaCoverArtProvider(
          releaseId: 'rel-1',
          thumbnails: const {'500': 'https://example.invalid/t500'},
        ),
      ]);
      final list = queue.collect();
      expect(list.length, 1);
      expect(list[0].source, CoverArtSource.caa);
    });
  });

  group('CoverArtImageList', () {
    test('getFrontImage returns the first front image', () {
      final list = CoverArtImageList([_back1200, _front250, _front500]);
      expect(list.getFrontImage(), _front250);
    });

    test('getFrontImage returns null when there is no front', () {
      expect(CoverArtImageList([_back1200]).getFrontImage(), isNull);
    });

    test('toBeSavedToTags with only-one-front yields the first front', () {
      final list = CoverArtImageList([_back1200, _front250, _front500]);
      final saved = list.toBeSavedToTags();
      expect(saved, [_front250]);
    });

    test('toBeSavedToTags with all fronts yields every front', () {
      final list = CoverArtImageList([_back1200, _front250, _front500]);
      final saved = list.toBeSavedToTags(
        settings: const CoverArtQueueSettings(embedOnlyOneFront: false),
      );
      expect(saved, [_back1200, _front250, _front500]);
    });

    test('toBeSavedToTags drops a candidate smaller than the previous', () {
      final previous = CoverArtImageList([_front500]);
      final list = CoverArtImageList([_front250]);
      expect(
        list.toBeSavedToTags(previousImages: previous),
        isEmpty,
      );
      expect(
        CoverArtImageList([_front500])
            .toBeSavedToTags(previousImages: CoverArtImageList([_front250])),
        hasLength(1),
      );
    });

    test('toBeSavedToTags is empty when saving to tags is off', () {
      final list = CoverArtImageList([_front500]);
      expect(
        list.toBeSavedToTags(
          settings: const CoverArtQueueSettings(saveImagesToTags: false),
        ),
        isEmpty,
      );
    });

    test('toBeSavedToFiles with only-one-front falls back to all images', () {
      const settings = CoverArtQueueSettings(
        saveImagesToFiles: true,
        saveOnlyOneFront: true,
      );
      expect(
        CoverArtImageList([_back1200]).toBeSavedToFiles(settings: settings),
        [_back1200],
      );
      expect(
        CoverArtImageList([_back1200, _front250])
            .toBeSavedToFiles(settings: settings),
        [_front250],
      );
    });

    test('toBeSavedToFiles rescues the bigger previous image on removal', () {
      const settings = CoverArtQueueSettings(
        saveImagesToFiles: true,
        saveOnlyOneFront: true,
        removeImagesFromTags: true,
      );
      final list = CoverArtImageList([_front250]);
      final saved = list.toBeSavedToFiles(
        settings: settings,
        previousImages: CoverArtImageList([_front500]),
      );
      expect(saved, [_front500]);
    });

    test('shouldRemoveImagesFromTags needs an external save to exist', () {
      const removeSettings = CoverArtQueueSettings(
        saveImagesToFiles: true,
        removeImagesFromTags: true,
      );
      expect(
        CoverArtImageList([_front500]).shouldRemoveImagesFromTags(
          settings: removeSettings,
        ),
        isTrue,
      );
      expect(
        CoverArtImageList([]).shouldRemoveImagesFromTags(
          settings: removeSettings,
        ),
        isFalse,
      );
      expect(
        CoverArtImageList([_front500]).shouldRemoveImagesFromTags(
          settings: const CoverArtQueueSettings(removeImagesFromTags: true),
        ),
        isFalse,
      );
    });

    test('stripFrontImages removes fronts only', () {
      final stripped =
          CoverArtImageList([_back1200, _front250]).stripFrontImages();
      expect(stripped.images, [_back1200]);
    });

    test('typesDict keeps the biggest image per type-set', () {
      final dict = CoverArtImageList([_front250, _front500]).typesDict();
      expect(dict['front'], _front500);
      final dict2 = CoverArtImageList([_front500, _front250]).typesDict();
      expect(dict2['front'], _front500);
    });
  });
}
