// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/workbench/parametric_eq_presets.dart';
import 'package:sovereign_tagger/workbench/workbench_filter_chain.dart';

void main() {
  group('buildWorkbenchFilterChain flat-curve guard (Q2)', () {
    test('Flat Curve alone throws the guard string', () {
      final flat = findParametricEqPreset('general_flat');
      expect(
        () => buildWorkbenchFilterChain(
          operation: 'Parametric EQ',
          parametricEqPreset: flat,
          sampleRateHz: 44100,
        ),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          workbenchEmptyChainError,
        )),
      );
    });

    test('Flat Curve plus a resample filter still throws the guard string', () {
      final flat = findParametricEqPreset('general_flat');
      expect(
        () => buildWorkbenchFilterChain(
          operation: 'Parametric EQ',
          parametricEqPreset: flat,
          sampleRateHz: 44100,
          resampleFilter: 'aresample=48000:resampler=soxr',
        ),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          workbenchEmptyChainError,
        )),
      );
    });

    test('Flat Curve plus a loudnorm filter still throws the guard string', () {
      final flat = findParametricEqPreset('general_flat');
      expect(
        () => buildWorkbenchFilterChain(
          operation: 'Parametric EQ',
          parametricEqPreset: flat,
          sampleRateHz: 44100,
          loudnormFilter: 'loudnorm=I=-14:LRA=11:TP=-1.5',
        ),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          workbenchEmptyChainError,
        )),
      );
    });

    test('non-flat preset plus resample succeeds with EQ filters present', () {
      final warm = findParametricEqPreset('general_warm_bass');
      final chain = buildWorkbenchFilterChain(
        operation: 'Parametric EQ',
        parametricEqPreset: warm,
        sampleRateHz: 44100,
        resampleFilter: 'aresample=48000:resampler=soxr',
      );
      expect(chain.first, 'aresample=48000:resampler=soxr');
      expect(chain.any((f) => f.startsWith('equalizer=f=')), isTrue);
      expect(chain.any((f) => f.startsWith('volume=')), isTrue);
    });

    test('non-flat preset plus loudnorm orders loudnorm first, then resample, then EQ', () {
      final warm = findParametricEqPreset('general_warm_bass');
      final chain = buildWorkbenchFilterChain(
        operation: 'Parametric EQ',
        parametricEqPreset: warm,
        sampleRateHz: 44100,
        resampleFilter: 'aresample=48000:resampler=soxr',
        loudnormFilter: 'loudnorm=I=-14:LRA=11:TP=-1.5',
      );
      expect(chain[0], 'loudnorm=I=-14:LRA=11:TP=-1.5');
      expect(chain[1], 'aresample=48000:resampler=soxr');
      expect(chain.any((f) => f.startsWith('equalizer=f=')), isTrue);
    });

    test('Normalize op with a loudnorm filter yields exactly that filter', () {
      expect(
        buildWorkbenchFilterChain(
          operation: 'Normalize Audio (LUFS -14)',
          loudnormFilter: 'loudnorm=I=-14:LRA=11:TP=-1.5',
        ),
        ['loudnorm=I=-14:LRA=11:TP=-1.5'],
      );
    });

    test('Normalize op without a loudnorm filter throws the guard string', () {
      expect(
        () => buildWorkbenchFilterChain(operation: 'Normalize Audio (LUFS -14)'),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          workbenchEmptyChainError,
        )),
      );
    });

    test('unknown op throws the no-chain error, not the empty-chain guard', () {
      expect(
        () => buildWorkbenchFilterChain(operation: 'No Such Op'),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          "ERR: OP 'No Such Op' HAS NO FILTER CHAIN.",
        )),
      );
    });

    test('Parametric EQ with no preset and all EQ at zero throws the EQ error', () {
      expect(
        () => buildWorkbenchFilterChain(operation: 'Parametric EQ'),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          'ERR: All EQ Bands At Zero. Nothing To Apply.',
        )),
      );
    });

    test('Parametric EQ with no preset and a non-zero band succeeds', () {
      final chain = buildWorkbenchFilterChain(operation: 'Parametric EQ', eqBass: 3.0);
      expect(chain, ['bass=g=3.0:f=100']);
    });

    test('15-band op with all bands at zero throws the EQ error', () {
      expect(
        () => buildWorkbenchFilterChain(
          operation: '15-Band Equalizer (AutoEq)',
          eq15Bands: List<double>.filled(15, 0.0),
        ),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          'ERR: All EQ Bands At Zero. Nothing To Apply.',
        )),
      );
    });

    test('15-band op with one non-zero band succeeds', () {
      final bands = List<double>.filled(15, 0.0)..[0] = 2.5;
      final chain = buildWorkbenchFilterChain(
        operation: '15-Band Equalizer (AutoEq)',
        eq15Bands: bands,
      );
      expect(chain, ['equalizer=f=25:t=q:w=1.2:g=2.5']);
    });

    test('Apply Fades without a duration throws the fade error', () {
      expect(
        () => buildWorkbenchFilterChain(operation: 'Apply Fades'),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          'ERR: Cannot Determine Duration For Fade Out Point.',
        )),
      );
    });
  });

  group('buildWorkbenchOperationFilters empty-op results (no chain guard)', () {
    test('Apply Fades with zero fades yields no filters at op level', () {
      expect(
        buildWorkbenchOperationFilters(
          operation: 'Apply Fades',
          durationMs: 60000,
          fadeInSec: 0.0,
          fadeOutSec: 0.0,
        ),
        isEmpty,
      );
    });

    test('Granular DSP at defaults yields no filters at op level', () {
      expect(
        buildWorkbenchOperationFilters(operation: 'Granular Audio DSP (Speed/Reverb)'),
        isEmpty,
      );
    });

    test('Normalize yields no filters at op level; the loudnorm leg supplies them', () {
      expect(
        buildWorkbenchOperationFilters(operation: 'Normalize Audio (LUFS -14)'),
        isEmpty,
      );
    });

    test('chain builder keeps a resample-only render for an empty op', () {
      expect(
        buildWorkbenchFilterChain(
          operation: 'Apply Fades',
          durationMs: 60000,
          resampleFilter: 'aresample=48000:resampler=soxr',
        ),
        ['aresample=48000:resampler=soxr'],
      );
      expect(
        buildWorkbenchFilterChain(
          operation: 'Granular Audio DSP (Speed/Reverb)',
          resampleFilter: 'aresample=48000:resampler=soxr',
        ),
        ['aresample=48000:resampler=soxr'],
      );
    });

    test('chain builder throws the guard only when op plus composition are empty', () {
      expect(
        () => buildWorkbenchFilterChain(operation: 'Apply Fades', durationMs: 60000),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          workbenchEmptyChainError,
        )),
      );
    });
  });
}
