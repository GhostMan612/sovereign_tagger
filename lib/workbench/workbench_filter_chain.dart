// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dsp_builders.dart';
import 'parametric_eq_presets.dart';

const String workbenchEmptyChainError =
    "ERR: CHAIN BUILT NO FILTERS. Check op settings (all EQ at zero, no speed/reverb change).";

List<String> buildWorkbenchOperationFilters({
  required String operation,
  int? durationMs,
  ParametricEqPreset? parametricEqPreset,
  int? sampleRateHz,
  double fadeInSec = 0.0,
  double fadeOutSec = 0.0,
  double silenceSec = 2.0,
  bool silenceAtStart = false,
  int? deleteRegionStartMs,
  int? deleteRegionEndMs,
  double deessIntensity = 0.5,
  double limitLevel = 0.9,
  double chorusDepthMs = 2.0,
  double compandGainDb = 0.0,
  double eqBass = 0.0,
  double eqLowMid = 0.0,
  double eqMid = 0.0,
  double eqHighMid = 0.0,
  double eqTreble = 0.0,
  double audioSpeed = 1.0,
  String pitchMode = "VARISPEED (pitch+tempo)",
  bool isReversed = false,
  double reverbIntensity = 0.0,
  double compRatio = 4.0,
  List<double> eq15Bands = const [],
}) {
  final filters = <String>[];
  switch (operation) {
    case "Apply Fades":
      if (durationMs == null) throw StateError("ERR: Cannot Determine Duration For Fade Out Point.");
      filters.addAll(buildFadeFilter(fadeInSec: fadeInSec, fadeOutSec: fadeOutSec, totalDurationSec: durationMs / 1000.0));
      break;
    case "Fold To Mono":
      filters.add(buildMonoFoldFilter());
      break;
    case "Insert Silence":
      filters.add(buildInsertSilenceFilter(silenceSec: silenceSec, atStart: silenceAtStart));
      break;
    case "Delete Region": {
      final sMs = deleteRegionStartMs ?? 0;
      final eMs = deleteRegionEndMs ?? 0;
      filters.add(buildDeleteRegionFilter(startSec: sMs / 1000.0, endSec: eMs / 1000.0));
      break;
    }
    case "Click/Pop Repair (adeclick)":
      filters.add(buildDeclickFilter());
      break;
    case "De-Esser":
      filters.add(buildDeEsserFilter(intensity: deessIntensity));
      break;
    case "Limiter":
      filters.add(buildLimiterFilter(limit: limitLevel));
      break;
    case "Multiband Compress (mcompand)":
      filters.add(buildMcompandFilter());
      break;
    case "DC/Rumble Fix (highpass)":
      filters.add(buildHighpassFilter());
      break;
    case "Trim Silence":
      filters.add(buildTrimSilenceFilter(precise: false));
      break;
    case "Trim To Silence (Precise)":
      filters.add(buildTrimSilenceFilter(precise: true));
      break;
    case "Chorus (spatial)":
      filters.add(buildChorusFilter(depthMs: chorusDepthMs));
      break;
    case "Compand (dynamic shaping)":
      filters.add(buildCompandFilter(gainDb: compandGainDb));
      break;
    case "Firequalizer Curve EQ":
      filters.add(buildFirequalizerCurve(bass: eqBass, lowMid: eqLowMid, mid: eqMid, highMid: eqHighMid, treble: eqTreble));
      break;
    case "Granular Audio DSP (Speed/Reverb)":
      filters.addAll(buildGranularSpeedFilter(speed: audioSpeed, pitchMode: pitchMode, isReversed: isReversed, reverbIntensity: reverbIntensity));
      break;
    case "AI Denoise (afftdn)":
      filters.add(buildDenoiseFilter());
      break;
    case "Parametric EQ": {
      if (parametricEqPreset != null) {
        final preamp = recommendedPreampDb(parametricEqPreset);
        final eqFilters = buildParametricEqFilters(parametricEqPreset, sampleRateHz: sampleRateHz);
        if (eqFilters.isEmpty) throw StateError(workbenchEmptyChainError);
        if (preamp < 0) filters.add('volume=${preamp.toStringAsFixed(0)}dB');
        filters.addAll(eqFilters);
      } else {
        filters.addAll(buildEqFilter(bass: eqBass, lowMid: eqLowMid, mid: eqMid, highMid: eqHighMid, treble: eqTreble));
      }
      break;
    }
    case "Compress Dynamics":
      filters.add(buildCompressorFilter(ratio: compRatio));
      break;
    case "15-Band Equalizer (AutoEq)":
      filters.addAll(build15BandEqFilter(eq15Bands));
      break;
    case "Normalize Audio (LUFS -14)":
      break;
    default:
      throw StateError("ERR: OP '$operation' HAS NO FILTER CHAIN.");
  }
  return filters;
}

List<String> buildWorkbenchFilterChain({
  required String operation,
  int? durationMs,
  ParametricEqPreset? parametricEqPreset,
  int? sampleRateHz,
  String resampleFilter = '',
  String? loudnormFilter,
  double fadeInSec = 0.0,
  double fadeOutSec = 0.0,
  double silenceSec = 2.0,
  bool silenceAtStart = false,
  int? deleteRegionStartMs,
  int? deleteRegionEndMs,
  double deessIntensity = 0.5,
  double limitLevel = 0.9,
  double chorusDepthMs = 2.0,
  double compandGainDb = 0.0,
  double eqBass = 0.0,
  double eqLowMid = 0.0,
  double eqMid = 0.0,
  double eqHighMid = 0.0,
  double eqTreble = 0.0,
  double audioSpeed = 1.0,
  String pitchMode = "VARISPEED (pitch+tempo)",
  bool isReversed = false,
  double reverbIntensity = 0.0,
  double compRatio = 4.0,
  List<double> eq15Bands = const [],
}) {
  final filters = buildWorkbenchOperationFilters(
    operation: operation,
    durationMs: durationMs,
    parametricEqPreset: parametricEqPreset,
    sampleRateHz: sampleRateHz,
    fadeInSec: fadeInSec,
    fadeOutSec: fadeOutSec,
    silenceSec: silenceSec,
    silenceAtStart: silenceAtStart,
    deleteRegionStartMs: deleteRegionStartMs,
    deleteRegionEndMs: deleteRegionEndMs,
    deessIntensity: deessIntensity,
    limitLevel: limitLevel,
    chorusDepthMs: chorusDepthMs,
    compandGainDb: compandGainDb,
    eqBass: eqBass,
    eqLowMid: eqLowMid,
    eqMid: eqMid,
    eqHighMid: eqHighMid,
    eqTreble: eqTreble,
    audioSpeed: audioSpeed,
    pitchMode: pitchMode,
    isReversed: isReversed,
    reverbIntensity: reverbIntensity,
    compRatio: compRatio,
    eq15Bands: eq15Bands,
  );
  if (resampleFilter.isNotEmpty) filters.insert(0, resampleFilter);
  if (loudnormFilter != null) filters.insert(0, loudnormFilter);
  if (filters.isEmpty) throw StateError(workbenchEmptyChainError);
  return filters;
}
