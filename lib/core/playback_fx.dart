// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'eq_mapper.dart';
import 'eq15_contract.dart';

class PlaybackFx {
  static final ValueNotifier<List<double>> eqGains = ValueNotifier<List<double>>(List<double>.filled(15, 0.0));
  static final ValueNotifier<bool> eqEnabled = ValueNotifier<bool>(false);
  static final ValueNotifier<List<double>> deviceBands = ValueNotifier<List<double>>(const []);
  static final ValueNotifier<String> eqBackend = ValueNotifier<String>('pending');
  static final ValueNotifier<String> replayGainMode = ValueNotifier<String>('track');
  static final ValueNotifier<double> replayGainPreamp = ValueNotifier<double>(0.0);
  static final ValueNotifier<double> fadeSeconds = ValueNotifier<double>(0.0);

  static const MethodChannel _fxChannel = MethodChannel('com.sovereign.tagger/audio_fx');
  static int _attachedSessionId = 0;
  static String _attachedBackend = 'pending';
  static AudioPlayer? _player;
  static double _rgVolume = 1.0;

  @visibleForTesting
  static Future<void> Function(AudioPlayer)? initOverrideForTest;
  static double _rgBoostDb = 0.0;
  static double _fadeFactor = 1.0;
  static double _sleepFactor = 1.0;
  static double _duckFactor = 1.0;
  static double _lastVolume = -1;
  static int? _lastIndex;
  static Map<String, String> _lastTags = const {};

  static AudioPipeline createPipeline() => AudioPipeline(androidAudioEffects: const []);

  static Future<void> init(AudioPlayer player) async {
    final override = initOverrideForTest;
    if (override != null) return override(player);
    _player = player;
    try {
      final prefs = await SharedPreferences.getInstance();
      final gains = List<double>.generate(15, (i) => prefs.getDouble('eq15_band_$i') ?? 0.0);
      eqGains.value = Eq15Contract.validateGains(gains);
      eqEnabled.value = prefs.getBool('eq_enabled') ?? eqGains.value.any((g) => g != 0);
      replayGainMode.value = prefs.getString('rg_mode') ?? 'track';
      replayGainPreamp.value = prefs.getDouble('rg_preamp') ?? 0.0;
      fadeSeconds.value = prefs.getDouble('crossfade_duration') ?? 0.0;
      debugPrint('SOVEREIGN FX: prefs eqEnabled=${eqEnabled.value} crossfade=${fadeSeconds.value} rgMode=${replayGainMode.value}');
    } catch (e) {
      debugPrint('SOVEREIGN FX: prefs load failed ($e) - using defaults');
    }

    player.positionStream.listen(_onPosition);
    player.currentIndexStream.listen((index) {
      if (index != _lastIndex) {
        _lastIndex = index;
        _fadeFactor = fadeSeconds.value > 0 ? 0.05 : 1.0;
        _pushVolume();
      }
    });
    player.androidAudioSessionIdStream.listen((sid) {
      if (sid != null && sid > 0 && sid != _attachedSessionId) {
        unawaited(attachSession(sid));
      }
    });
    final initialSid = player.androidAudioSessionId;
    if (initialSid != null && initialSid > 0) {
      unawaited(attachSession(initialSid));
    }
    _pushVolume();
  }

  static Future<void> attachSession(int sessionId) async {
    try {
      final raw = await _fxChannel.invokeMethod<Map<Object?, Object?>>(
        'attachSession', {'sessionId': sessionId},
      );
      final capability = Eq15Contract.parseCapabilities(raw);
      _attachedSessionId = sessionId;
      _attachedBackend = capability.backend;
      eqBackend.value = capability.backend;
      deviceBands.value = capability.bandsHz;
      debugPrint('SOVEREIGN FX: session=$sessionId backend=${capability.backend} bands=${capability.bandsHz.length}');
      if (capability.available) await applyEq();
      await _applyBoost();
    } catch (e) {
      _attachedBackend = 'unavailable';
      eqBackend.value = 'unavailable';
      deviceBands.value = const [];
      debugPrint('SOVEREIGN FX: attachSession unavailable ($e); playback continues dry');
    }
  }

  static Future<bool> applyEq({List<double>? gains}) async {
    try {
      final snapshot = Eq15Contract.validateGains(gains ?? eqGains.value);
      if (_attachedSessionId <= 0) {
        final sid = _player?.androidAudioSessionId;
        if (sid != null && sid > 0) {
          await attachSession(sid);
          if (gains == null) {
            return _attachedBackend == 'dynamics15' || _attachedBackend == 'legacy';
          }
        }
      }
      if (_attachedBackend == 'unavailable' || _attachedBackend == 'pending') return false;
      final applied = await _fxChannel.invokeMethod<bool>('applyEq', {
        'enabled': eqEnabled.value,
        'gainsDb': snapshot,
      });
      if (applied != true) {
        eqBackend.value = 'error';
        debugPrint('SOVEREIGN FX: native EQ rejected update');
        return false;
      }
      eqBackend.value = _attachedBackend;
      return true;
    } catch (e) {
      eqBackend.value = 'error';
      debugPrint('SOVEREIGN FX: applyEq FAILED ($e); playback remains available');
      return false;
    }
  }

  static Future<EqReadback> readEq() async {
    try {
      final raw = await _fxChannel.invokeMethod<Map<Object?, Object?>>('readEq');
      return Eq15Contract.parseReadback(raw);
    } catch (e) {
      debugPrint('SOVEREIGN FX: readEq FAILED ($e)');
      return const EqReadback('unavailable', false, []);
    }
  }

  static Future<bool> setEqGains(List<double> gains, {bool persist = false}) async {
    final snapshot = Eq15Contract.validateGains(gains);
    eqGains.value = snapshot;
    final applied = await applyEq(gains: snapshot);
    if (persist) {
      await saveEqPresetBands(snapshot);
    }
    return applied;
  }

  static Future<void> saveEqPresetBands(List<double> gains) async {
    final snapshot = Eq15Contract.validateGains(gains);
    final prefs = await SharedPreferences.getInstance();
    final previous = List<double?>.generate(15, (i) => prefs.getDouble('eq15_band_$i'));
    var nativeOk = false;
    try {
      nativeOk = await _fxChannel
              .invokeMethod<bool>('saveEqPreset', {'gainsDb': snapshot})
              .timeout(const Duration(seconds: 5)) ==
          true;
    } on MissingPluginException catch (_) {
    } on PlatformException catch (_) {
    } on TimeoutException catch (_) {
    }
    if (nativeOk) {
      await prefs.reload();
      return;
    }
    try {
      for (var i = 0; i < 15; i++) {
        if (!await prefs.setDouble('eq15_band_$i', snapshot[i])) {
          throw StateError('Preference write rejected for EQ band $i');
        }
      }
    } catch (error) {
      var restored = true;
      for (var i = 0; i < 15; i++) {
        try {
          final value = previous[i];
          final ok = value == null
              ? await prefs.remove('eq15_band_$i')
              : await prefs.setDouble('eq15_band_$i', value);
          if (!ok) restored = false;
        } catch (_) {
          restored = false;
        }
      }
      throw StateError(restored
          ? 'EQ preference write failed; previous preset restored. Retry Save. ($error)'
          : 'EQ preference write failed; restoring previous preferences also failed. Retry Save. ($error)');
    }
  }

  static Future<void> setEqEnabled(bool enabled) async {
    eqEnabled.value = enabled;
    await applyEq();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('eq_enabled', enabled);
  }

  static Future<void> setReplayGainMode(String mode) async {
    replayGainMode.value = mode;
    applyTrackGain(_lastTags);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('rg_mode', mode);
  }

  static Future<void> setReplayGainPreamp(double db) async {
    replayGainPreamp.value = db;
    applyTrackGain(_lastTags);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('rg_preamp', db);
  }

  static Future<void> setFadeSeconds(double seconds) async {
    fadeSeconds.value = seconds;
    if (seconds <= 0) {
      _fadeFactor = 1.0;
      _pushVolume();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('crossfade_duration', seconds);
  }

  static void applyTrackGain(Map<String, String> tags) {
    _lastTags = tags;
    final mode = replayGainMode.value;
    var gain = double.nan;
    var peak = 0.0;
    if (mode != 'off') {
      final albumGain = EqMapper.parseGainDb(tags['REPLAYGAIN_ALBUM_GAIN']);
      final trackGain = EqMapper.parseGainDb(tags['REPLAYGAIN_TRACK_GAIN']);
      final useAlbum = mode == 'album' && !albumGain.isNaN;
      gain = useAlbum ? albumGain : trackGain;
      peak = double.tryParse((useAlbum ? tags['REPLAYGAIN_ALBUM_PEAK'] : tags['REPLAYGAIN_TRACK_PEAK']) ?? '') ?? 0.0;
    }
    final rg = EqMapper.replayGain(gainDb: gain, peak: peak, preampDb: gain.isNaN ? 0 : replayGainPreamp.value);
    _rgVolume = rg.volume;
    _rgBoostDb = rg.boostDb;
    _applyBoost();
    _pushVolume();
  }

  static Future<void> _applyBoost() async {
    try {
      if (_attachedSessionId > 0) {
        await _fxChannel.invokeMethod('applyLoudness', {
          'enabled': _rgBoostDb > 0.05,
          'boostDb': _rgBoostDb,
        });
      }
    } catch (e) {
      debugPrint('SOVEREIGN FX: replaygain boost FAILED ($e)');
    }
  }

  static void setSleepFactor(double factor) {
    _sleepFactor = factor.clamp(0.0, 1.0);
    _pushVolume();
  }

  static void setDuckFactor(double factor) {
    _duckFactor = factor.clamp(0.0, 1.0);
    _pushVolume();
  }

  @visibleForTesting
  static double get duckFactor => _duckFactor;

  @visibleForTesting
  static double get effectiveVolume => (_rgVolume * _fadeFactor * _sleepFactor * _duckFactor).clamp(0.0, 1.0);

  static void _onPosition(Duration position) {
    final player = _player;
    final fade = fadeSeconds.value;
    if (player == null || fade <= 0) return;
    final duration = player.duration;
    final fadeMs = fade * 1000;
    var factor = 1.0;
    if (position.inMilliseconds < fadeMs) {
      factor = position.inMilliseconds / fadeMs;
    }
    if (duration != null && duration > Duration.zero && (player.hasNext || player.loopMode == LoopMode.one)) {
      final remaining = (duration - position).inMilliseconds;
      if (remaining < fadeMs) {
        final out = remaining / fadeMs;
        if (out < factor) factor = out;
      }
    }
    _fadeFactor = factor.clamp(0.05, 1.0);
    _pushVolume();
  }

  static void _pushVolume() {
    final player = _player;
    if (player == null) return;
    final v = effectiveVolume;
    if ((v - _lastVolume).abs() < 0.01 && v != 0 && v != 1) return;
    if (v == _lastVolume) return;
    if (v == 0.0) debugPrint('SOVEREIGN FX: volume driven to ZERO (rg=$_rgVolume fade=$_fadeFactor sleep=$_sleepFactor duck=$_duckFactor) - this is the mute signature');
    _lastVolume = v;
    player.setVolume(v);
  }
}
