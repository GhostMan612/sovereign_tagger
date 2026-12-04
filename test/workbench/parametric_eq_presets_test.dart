// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/workbench/dsp_builders.dart';
import 'package:sovereign_tagger/workbench/parametric_eq_presets.dart';

void main() {
  group('corpus invariants', () {
    test('ships twelve original house presets across four categories', () {
      expect(parametricEqPresets.length, 12);
      expect(parametricEqCategories, [
        'General',
        'Headphones',
        'Speakers',
        'Voice/Podcast',
      ]);
      expect(parametricEqPresets.every((p) => p.name.trim().isNotEmpty), isTrue);
      expect(parametricEqPresets.every((p) => parametricEqCategories.contains(p.category)), isTrue);
      expect(parametricEqPresets.every((p) => p.bands.isNotEmpty), isTrue);
    });

    test('every preset id is unique, lowercase and slug-shaped', () {
      final ids = parametricEqPresets.map((p) => p.id).toList();
      expect(ids.toSet().length, ids.length);
      for (final id in ids) {
        expect(id, matches(r'^[a-z0-9]+(_[a-z0-9]+)+$'));
      }
    });

    test('bare names may repeat without colliding on id', () {
      expect(findParametricEqPreset('headphones_vocal_clarity'), isNotNull);
      expect(findParametricEqPreset('voice_podcast_clarity'), isNotNull);
      expect(findParametricEqPreset('no-such-preset'), isNull);
    });

    test('no non-finite or out-of-range bands', () {
      for (final p in parametricEqPresets) {
        for (final b in p.bands) {
          expect(b.freqHz.isFinite, isTrue);
          expect(b.gainDb.isFinite, isTrue);
          expect(b.q.isFinite, isTrue);
          if (b.bypass) continue;
          expect(b.freqHz, inInclusiveRange(20, 20000));
          expect(b.q, inInclusiveRange(0.1, 10.0));
          expect(b.gainDb, inInclusiveRange(-24, 24));
        }
      }
    });

    test('only the flat curve is an intentional no-op', () {
      for (final p in parametricEqPresets) {
        final hasActiveGain = p.bands.any((b) => !b.bypass && b.gainDb.abs() >= 0.05);
        expect(hasActiveGain, p.id != 'general_flat', reason: '${p.id} chain state');
      }
    });
  });

  group('buildParametricEqFilters', () {
    const synth = ParametricEqPreset('test_synth', 'SYNTH', 'General', [
      ParametricEqBand(1000, 3.5, 1.2, false),
      ParametricEqBand(2000, 0, 0.7, false),
      ParametricEqBand(3000, 2, 1, true),
    ]);

    test('emits FFmpeg equalizer syntax for active non-zero bands only', () {
      expect(buildParametricEqFilters(synth), [
        'equalizer=f=1000:t=q:w=1.20:g=3.5',
      ]);
    });

    test('returns empty for all-bypassed and all-zero presets', () {
      const bypassed = ParametricEqPreset('test_bypass', 'SYNTH', 'General', [
        ParametricEqBand(1000, 6, 1, true),
      ]);
      const zero = ParametricEqPreset('test_zero', 'SYNTH', 'General', [
        ParametricEqBand(1000, 0, 1, false),
        ParametricEqBand(2000, 0.04, 1, false),
      ]);
      expect(buildParametricEqFilters(bypassed), isEmpty);
      expect(buildParametricEqFilters(zero), isEmpty);
    });

    test('clamps bands at or above Nyquist when a sample rate is supplied', () {
      const nyquist = ParametricEqPreset('test_nyquist', 'SYNTH', 'General', [
        ParametricEqBand(20000, 6, 1, false),
      ]);
      expect(buildParametricEqFilters(nyquist), [
        'equalizer=f=20000:t=q:w=1.00:g=6.0',
      ]);
      expect(buildParametricEqFilters(nyquist, sampleRateHz: 44100), [
        'equalizer=f=20000:t=q:w=1.00:g=6.0',
      ]);
      expect(buildParametricEqFilters(nyquist, sampleRateHz: 32000), [
        'equalizer=f=15900:t=q:w=1.00:g=6.0',
      ]);
    });

    test('flat curve never produces an empty -af argument', () {
      final flat = findParametricEqPreset('general_flat');
      expect(flat, isNotNull);
      final filters = buildParametricEqFilters(flat!, sampleRateHz: null);
      expect(filters, isEmpty);
      expect(buildAudioFilterChainArg(filters), isEmpty);
      expect(buildAudioFilterChainArg([]), isEmpty);
      expect(buildAudioFilterChainArg(['volume=-4dB']), '-af "volume=-4dB"');
    });

    test('all non-flat chains are well formed and bounded', () {
      for (final p in parametricEqPresets) {
        final chain = buildParametricEqFilters(p, sampleRateHz: 44100);
        if (p.id == 'general_flat') {
          expect(chain, isEmpty);
          continue;
        }
        expect(chain, isNotEmpty);
        for (final filter in chain) {
          expect(filter, matches(r'^equalizer=f=\d+:t=q:w=\d+\.\d{2}:g=-?\d+\.\d$'));
        }
      }
    });
  });

  group('flat-curve guard contract', () {
    int activeBandCount(ParametricEqPreset p) =>
        p.bands.where((b) => !b.bypass && b.gainDb.abs() >= 0.05).length;

    test('general_flat counts zero active bands under the label predicate', () {
      final flat = findParametricEqPreset('general_flat');
      expect(flat, isNotNull);
      expect(activeBandCount(flat!), 0);
      for (final p in parametricEqPresets) {
        if (p.id == 'general_flat') continue;
        expect(activeBandCount(p), greaterThan(0), reason: p.id);
      }
    });

    test('flat curve yields no filters and no preamp volume sidecar', () {
      final flat = findParametricEqPreset('general_flat');
      expect(flat, isNotNull);
      expect(buildParametricEqFilters(flat!, sampleRateHz: 44100), isEmpty);
      expect(recommendedPreampDb(flat), 0);
    });
  });

  group('recommendedPreampDb', () {
    test('returns negative peak boost so positive gains do not clip', () {
      const boost = ParametricEqPreset('test_boost', 'SYNTH', 'General', [
        ParametricEqBand(100, 6, 1, false),
        ParametricEqBand(1000, 18, 1, false),
        ParametricEqBand(5000, -6, 1, false),
        ParametricEqBand(8000, 3, 1, true),
      ]);
      expect(recommendedPreampDb(boost), -18);
      const cuts = ParametricEqPreset('test_cuts', 'SYNTH', 'General', [
        ParametricEqBand(1000, -6, 1, false),
      ]);
      expect(recommendedPreampDb(cuts), 0);
    });

    test('preamp plus EQ chain is safe for every preset', () {
      for (final p in parametricEqPresets) {
        final preamp = recommendedPreampDb(p);
        expect(preamp, lessThanOrEqualTo(0));
        final chain = buildParametricEqFilters(p, sampleRateHz: 48000);
        if (p.id == 'general_flat') {
          expect(chain, isEmpty);
          expect(preamp, 0);
          continue;
        }
        expect(chain, isNotEmpty);
        if (preamp < 0) {
          expect('volume=${preamp.toStringAsFixed(0)}dB',
              matches(r'^volume=-\d+dB$'));
        }
      }
    });
  });

  group('searchParametricEqPresets', () {
    test('empty query returns the full curated set', () {
      expect(searchParametricEqPresets('').length, 12);
      expect(searchParametricEqPresets('   ').length, 12);
    });

    test('is case-insensitive and matches names, ids and partials', () {
      final lower = searchParametricEqPresets('vocal');
      final upper = searchParametricEqPresets('VOCAL');
      expect(lower, isNotEmpty);
      expect(lower.map((p) => p.id), upper.map((p) => p.id));
      expect(searchParametricEqPresets('PODCAST').map((p) => p.id),
          contains('voice_podcast_clarity'));
    });

    test('filters by exact category and combines with the query', () {
      final voice = searchParametricEqPresets('', category: 'Voice/Podcast');
      expect(voice.length, 2);
      expect(voice.every((p) => p.category == 'Voice/Podcast'), isTrue);
      expect(
        searchParametricEqPresets('podcast', category: 'Speakers'),
        isEmpty,
      );
      expect(
        searchParametricEqPresets('podcast', category: 'Voice/Podcast'),
        isNotEmpty,
      );
    });

    test('returns empty for unknown queries and unknown categories', () {
      expect(searchParametricEqPresets('no-such-device-xyz'), isEmpty);
      expect(searchParametricEqPresets('', category: 'Unknown'), isEmpty);
    });
  });
}
