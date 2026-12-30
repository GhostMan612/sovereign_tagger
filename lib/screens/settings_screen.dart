// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../core/build_provenance.dart';
import '../core/tap_feedback.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/secret_store.dart';
import '../core/cloud_pcloud.dart';
import '../core/cloud_settings.dart';
import '../core/cloud_source.dart';
import '../core/doctor_state.dart';
import '../core/frame_telemetry.dart';
import '../core/cyber_tap_feedback.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:ffmpeg_kit_extended_flutter/ffmpeg_kit_extended_flutter.dart';
import '../core/embedding_model.dart';
import '../core/embedding_service.dart';
import '../core/ffmpeg_executor.dart';
import '../core/ghost_settings.dart';
import '../core/feedback_settings.dart';
import '../core/model_lifecycle.dart';
import '../core/storage_client.dart';
import '../core/backup_status.dart';
import '../core/biometric_gate.dart';
import '../core/vault_backup.dart';
import '../core/vault_rollback.dart';
import '../core/whisper_model.dart';
import '../screens/main_shell.dart';
import '../services/ghost_brain.dart';
import '../widgets/ghost_memory_reset_button.dart';
import '../services/ghost_vector_index.dart';
import '../tabs/tab_library.dart';
import '../widgets/cyber_backdrop.dart';
import '../widgets/machine_rain.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _geniusKeyCtrl = TextEditingController();
  final TextEditingController _acrHostCtrl = TextEditingController();
  final TextEditingController _acrKeyCtrl = TextEditingController();
  final TextEditingController _acrSecretCtrl = TextEditingController();
  final TextEditingController _hfTokenCtrl = TextEditingController();
  final TextEditingController _pcloudClientIdCtrl = TextEditingController();
  final TextEditingController _pcloudRootCtrl = TextEditingController();
  final TextEditingController _pcloudCacheCtrl = TextEditingController();
  final TextEditingController _pcloudTokenCtrl = TextEditingController();

  static const MethodChannel _storageChannel = MethodChannel('com.sovereign.tagger/storage');
  static const MethodChannel _pcloudAuthChannel = MethodChannel('com.sovereign.tagger/pcloud_auth');

  String _pcloudStatus = '';
  bool _pcloudBusy = false;
  CloudScope _pcloudScope = CloudScope.appFolder;
  CloudPlaybackPolicy _pcloudPolicy = CloudPlaybackPolicy.streamByDefault;
  String _pcloudAuthHost = CloudSettings.authorizeHostUs;

  bool _isSaving = false;
  bool _isUpdating = false;
  String _cacheStatus = "System Ready.";
  String _updateStatus = "Core Engine Is Ready.";
  DoctorState? _doctorState;
  String _bundledYtDlpVersion = "";
  String _activeYtDlpVersion = "";
  String _activeYtDlpSource = "";
  String _pendingYtDlpVersion = "";
  bool _restartRequiredForUpdate = false;
  bool _recoveryRequiredForUpdate = false;
  String _rolledBackFromVersion = "";
  String _overlayLastError = "";
  bool _dartSpider = false;
  bool _isProbing = false;
  String _probeReport = "";
  String _provenance = "";
  bool _whisperReady = false;
  bool _whisperDownloading = false;
  bool _whisperCancelRequested = false;
  double _whisperProgress = 0.0;
  String _whisperStatus = "NOT INSTALLED — OFFLINE FALLBACK UNAVAILABLE";

  bool _isBackingUp = false;
  bool _isRestoring = false;
  bool _isVerifying = false;
  bool _isRecoveringJournal = false;
  String _backupStatus = "System Ready.";
  List<Map<String, String>> _pendingRecoveries = [];
  bool _isLoadingRecoveries = false;
  String _recoveryStatus = "";
  bool _isSelfTesting = false;
  String _selfTestReport = "";

  @override
  void initState() {
    super.initState();
    ModelLifecycle.instance.ensureInitialized();
    unawaited(GhostVectorIndex.instance.loadFromDiskIfNeeded().catchError((Object error) {
      debugPrint('GHOST_VECTOR_INDEX: warm-up load failed: $error');
    }));
    _loadKeys();
    _loadPendingRecoveries();
    unawaited(_loadProvenance());
    unawaited(_loadWhisperStatus());
    unawaited(_loadUpdaterStatus());
  }

  Future<void> _loadProvenance() async {
    final provenance = await BuildProvenance.load();
    if (!mounted) return;
    setState(() {
      _provenance = provenance == null
          ? 'UNAVAILABLE — this build is not traceable to a source commit.'
          : provenance.identityLine;
    });
  }

  Future<void> _loadKeys() async {
    final prefs = await SharedPreferences.getInstance();
    await CloudSettings.load(prefs);
    final geniusKey = await SecretStore.read(prefs, 'genius_key');
    final acrKey = await SecretStore.read(prefs, 'acr_key');
    final acrSecret = await SecretStore.read(prefs, 'acr_secret');
    final hfToken = await SecretStore.read(prefs, 'hf_token');
    if (!mounted) return;
    setState(() {
      _geniusKeyCtrl.text = geniusKey;
      _acrHostCtrl.text = prefs.getString('acr_host') ?? "";
      _acrKeyCtrl.text = acrKey;
      _acrSecretCtrl.text = acrSecret;
      _hfTokenCtrl.text = hfToken;
      _dartSpider = prefs.getBool('dart_spider') ?? false;
      _pcloudClientIdCtrl.text = CloudSettings.clientId;
      _pcloudRootCtrl.text = CloudSettings.rootFolderPath;
      _pcloudCacheCtrl.text = CloudSettings.cacheMb.toString();
      _pcloudScope = CloudSettings.scope;
      _pcloudPolicy = CloudSettings.policy;
      _pcloudAuthHost = CloudSettings.authorizeHost;
      _pcloudStatus = CloudSettings.hasToken ? 'CONNECTED — REGION ${CloudSettings.apiHostLabel.value}.' : 'NOT CONNECTED.';
    });

    GhostSettings.load(prefs);
  }

  Future<void> _saveKeys() async {
    TapFeedback.machineTap();
    setState(() => _isSaving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await SecretStore.write(prefs, 'genius_key', _geniusKeyCtrl.text.trim());
      await prefs.setString('acr_host', _acrHostCtrl.text.trim());
      await SecretStore.write(prefs, 'acr_key', _acrKeyCtrl.text.trim());
      await SecretStore.write(prefs, 'acr_secret', _acrSecretCtrl.text.trim());
      await SecretStore.write(prefs, 'hf_token', _hfTokenCtrl.text.trim());
      await _savePcloudSettings();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('CREDENTIALS SAVED IN ANDROID KEYSTORE VAULT.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('CREDENTIAL VAULT ERROR — VERIFY WHICH CREDENTIALS WERE SAVED.')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _savePcloudSettings() async {
    await CloudSettings.setClientId(_pcloudClientIdCtrl.text.trim());
    await CloudSettings.setAuthorizeHost(_pcloudAuthHost);
    final root = _pcloudRootCtrl.text.trim();
    await CloudSettings.setRootFolder(path: root.isEmpty ? '/' : root, folderId: 0);
    await CloudSettings.setScope(_pcloudScope);
    await CloudSettings.setPolicy(_pcloudPolicy);
    final cacheMb = int.tryParse(_pcloudCacheCtrl.text.trim()) ?? CloudSettings.defaultCacheMb;
    await CloudSettings.setCacheMb(cacheMb);
  }

  Future<void> _connectPcloud() async {
    TapFeedback.machineTap();
    await CloudSettings.setClientId(_pcloudClientIdCtrl.text.trim());
    if (CloudSettings.clientId.isEmpty) {
      setState(() => _pcloudStatus = 'ENTER YOUR PCLOUD OAUTH CLIENT ID FIRST.');
      return;
    }
    final url = PCloudProvider.instance.buildAuthorizeUrl();
    setState(() {
      _pcloudBusy = true;
      _pcloudStatus = 'SIGN IN IN YOUR BROWSER — THE APP CATCHES THE RETURN.';
    });
    try {
      await _storageChannel.invokeMethod('openUrl', {'url': url.toString()});
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _pcloudBusy = false;
        _pcloudStatus = 'THE BROWSER WOULD NOT OPEN — OPEN THE SIGN-IN LINK BY HAND.';
      });
      return;
    }
    String? redirect;
    for (var i = 0; i < 40; i++) {
      await Future<void>.delayed(const Duration(seconds: 3));
      if (!mounted) return;
      try {
        redirect = await _pcloudAuthChannel.invokeMethod<String>('takePendingRedirect');
      } catch (_) {
        redirect = null;
      }
      if (redirect != null && redirect.isNotEmpty) break;
    }
    if (!mounted) return;
    setState(() => _pcloudBusy = false);
    if (redirect == null || redirect.isEmpty) {
      setState(() => _pcloudStatus = 'NO SIGN-IN CAME BACK — TRY AGAIN.');
      return;
    }
    final code = PCloudProvider.parseAuthCode(redirect);
    final auth = code == null ? null : await PCloudProvider.exchangeCode(code);
    if (!mounted) return;
    if (auth == null) {
      setState(() => _pcloudStatus = 'THE SIGN-IN RETURN WAS NOT READABLE — TRY AGAIN.');
      return;
    }
    await CloudSettings.setToken(token: auth.token, apiHost: auth.apiHost, locationId: auth.locationId);
    final ok = await PCloudProvider.instance.testConnection();
    if (!mounted) return;
    setState(() {
      _pcloudStatus = ok ? 'CONNECTED — REGION ${CloudSettings.apiHostLabel.value}.' : 'SIGNED IN, BUT PCLOUD WOULD NOT ANSWER — CHECK SIGNAL.';
    });
  }

  Future<void> _disconnectPcloud() async {
    TapFeedback.machineTap();
    setState(() => _pcloudBusy = true);
    await PCloudProvider.instance.signOut();
    if (!mounted) return;
    setState(() {
      _pcloudBusy = false;
      _pcloudStatus = 'DISCONNECTED.';
    });
  }

  Future<void> _savePastedToken() async {
    TapFeedback.machineTap();
    final pasted = _pcloudTokenCtrl.text.trim();
    if (pasted.isEmpty) {
      setState(() => _pcloudStatus = 'PASTE THE RETURN LINK OR THE TOKEN FIRST.');
      return;
    }
    PCloudAuthResult? auth;
    if (pasted.startsWith('sovereigntagger://')) {
      final code = PCloudProvider.parseAuthCode(pasted);
      auth = code == null ? null : await PCloudProvider.exchangeCode(code);
      if (!mounted) return;
    } else {
      final isEu = _pcloudAuthHost == CloudSettings.authorizeHostEu;
      auth = PCloudAuthResult(token: pasted, apiHost: isEu ? CloudRegion.eu.host : CloudRegion.us.host, locationId: isEu ? 2 : 1);
    }
    if (auth == null) {
      setState(() => _pcloudStatus = 'THAT LINK WAS NOT READABLE — TRY AGAIN.');
      return;
    }
    _pcloudTokenCtrl.clear();
    await CloudSettings.setToken(token: auth.token, apiHost: auth.apiHost, locationId: auth.locationId);
    final ok = await PCloudProvider.instance.testConnection();
    if (!mounted) return;
    setState(() {
      _pcloudStatus = ok ? 'CONNECTED — REGION ${CloudSettings.apiHostLabel.value}.' : 'TOKEN SAVED, BUT PCLOUD WOULD NOT ANSWER — CHECK SIGNAL.';
    });
  }

  Future<String?> _promptPassphrase({
    required String title,
    required String description,
    required String confirmText,
    bool allowEmpty = true,
  }) async {
    final ctrl = TextEditingController();
    var obscure = true;
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: SovereignState.accentColor.value),
            borderRadius: BorderRadius.zero,
          ),
          title: Text(title, style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 13, color: SovereignState.accentColor.value)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(description, style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.white70)),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                obscureText: obscure,
                style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 13, color: Colors.white),
                decoration: InputDecoration(
                  hintText: allowEmpty ? 'OPTIONAL PASSPHRASE' : 'PASSPHRASE REQUIRED',
                  hintStyle: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.white24),
                  suffixIcon: IconButton(
                    icon: Icon(obscure ? Icons.visibility : Icons.visibility_off, color: Colors.white54, size: 18),
                    onPressed: () => setDlgState(() => obscure = !obscure),
                  ),
                  enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: SovereignState.accentColor.value)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(null),
              child: const Text('CANCEL', style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white38)),
            ),
            TextButton(
              onPressed: () {
                final txt = ctrl.text.trim();
                if (!allowEmpty && txt.isEmpty) return;
                Navigator.of(ctx).pop(txt);
              },
              child: Text(confirmText, style: TextStyle(fontFamily: 'ShareTechMono', color: SovereignState.accentColor.value)),
            ),
          ],
        ),
      ),
    );
  }

  Future<String> _encrypt(String data, {String? passphrase}) => StorageClient.encryptConfig(data, passphrase: passphrase);

  Future<String> _decrypt(String data, {String? passphrase}) => StorageClient.decryptConfig(data, passphrase: passphrase);

  Future<void> _exportConfig() async {
    TapFeedback.machineTap();
    final passphrase = await _promptPassphrase(
      title: 'EXPORT CONFIG ENCRYPTION',
      description: 'ENTER A PASSPHRASE FOR PORTABLE AES-256-GCM ENCRYPTION, OR LEAVE EMPTY TO LOCK TO THIS DEVICE VIA ANDROID KEYSTORE.',
      confirmText: 'EXPORT',
      allowEmpty: true,
    );
    if (passphrase == null) return;
    final config = {
      "genius_key": _geniusKeyCtrl.text.trim(),
      "acr_host": _acrHostCtrl.text.trim(),
      "acr_key": _acrKeyCtrl.text.trim(),
      "acr_secret": _acrSecretCtrl.text.trim(),
      "hf_token": _hfTokenCtrl.text.trim(),
    };
    try {
      final encryptedData = await _encrypt(jsonEncode(config), passphrase: passphrase);
      final encryptedBytes = utf8.encode(encryptedData).length;
      final requiredBytes = backupFreeSpaceRequiredBytes(encryptedBytes);
      int? freeBytes;
      try {
        freeBytes = await StorageClient.getFreeSpaceBytes(path: 'external');
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('> ERR: FREE-SPACE CHECK FAILED: $e', style: const TextStyle(fontFamily: 'ShareTechMono')), backgroundColor: Colors.black, shape: const RoundedRectangleBorder(side: BorderSide(color: Colors.redAccent))));
        return;
      }
      if (freeBytes == null || freeBytes < requiredBytes) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('> ERR: NOT ENOUGH FREE SPACE FOR EXPORT: NEED $requiredBytes BYTES, HAVE ${freeBytes ?? 0}.', style: const TextStyle(fontFamily: 'ShareTechMono')), backgroundColor: Colors.black, shape: const RoundedRectangleBorder(side: BorderSide(color: Colors.redAccent))));
        return;
      }
      final fileName = await const MethodChannel('com.sovereign.tagger/storage').invokeMethod<String>('exportConfig', {'data': encryptedData});
      if (!mounted) return;
      if (fileName != null && fileName.isNotEmpty) {
        final mode = passphrase.isNotEmpty ? 'PORTABLE PASSPHRASE' : 'ANDROID KEYSTORE';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('> CONFIG EXPORTED (AES-256-GCM: $mode) TO DOWNLOADS/$fileName.', style: const TextStyle(fontFamily: 'ShareTechMono')), backgroundColor: Colors.black, shape: const RoundedRectangleBorder(side: BorderSide(color: Colors.cyanAccent))));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('> ERR: FAILED TO EXPORT CONFIG.', style: TextStyle(fontFamily: 'ShareTechMono')), backgroundColor: Colors.black, shape: RoundedRectangleBorder(side: BorderSide(color: Colors.redAccent))));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('> ERR: EXPORT FAULT: $e', style: const TextStyle(fontFamily: 'ShareTechMono')), backgroundColor: Colors.black, shape: const RoundedRectangleBorder(side: BorderSide(color: Colors.redAccent))));
    }
  }

  Future<void> _importConfig() async {
    TapFeedback.machineTap();
    final picked = await FilePicker.pickFile(type: FileType.any);
    if (picked != null && picked.path != null) {
      try {
        final file = File(picked.path!);
        final encryptedData = (await file.readAsString()).trim();
        String? passphrase;
        if (encryptedData.startsWith('SOV2:P:') || (encryptedData.startsWith('SOV2:') && !encryptedData.startsWith('SOV2:K:'))) {
          if (!mounted) return;
          passphrase = await _promptPassphrase(
            title: 'AUTHENTICATION REQUIRED',
            description: 'ENTER THE PASSPHRASE USED TO ENCRYPT THIS CONFIGURATION BINARY.',
            confirmText: 'DECRYPT',
            allowEmpty: false,
          );
          if (passphrase == null) return;
        }
        final decrypted = await _decrypt(encryptedData, passphrase: passphrase);
        final config = jsonDecode(decrypted);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text('> CONFIG IMPORTED. INITIATE SAVE PROTOCOL.', style: TextStyle(fontFamily: 'ShareTechMono')), backgroundColor: Colors.black, shape: RoundedRectangleBorder(side: BorderSide(color: SovereignState.accentColor.value))));
        setState(() {
          _geniusKeyCtrl.text = config["genius_key"] ?? "";
          _acrHostCtrl.text = config["acr_host"] ?? "";
          _acrKeyCtrl.text = config["acr_key"] ?? "";
          _acrSecretCtrl.text = config["acr_secret"] ?? "";
          _hfTokenCtrl.text = config["hf_token"] ?? "";
        });
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('> ERR: IMPORT FAILED: $e', style: const TextStyle(fontFamily: 'ShareTechMono')), backgroundColor: Colors.black, shape: const RoundedRectangleBorder(side: BorderSide(color: Colors.redAccent))));
      }
    }
  }

  Future<void> _purgeCache() async {
    TapFeedback.machineTap();
    setState(() => _cacheStatus = "Purging...");
    try {
      int count = 0;
      
      try {
        await FilePicker.clearTemporaryFiles();
      } catch (_) {}

      const storageChannel = MethodChannel('com.sovereign.tagger/storage');
      final cacheDir = Directory((await storageChannel.invokeMethod('getTempDirectory')).toString());
      if (cacheDir.existsSync()) {
        for (var file in cacheDir.listSync(recursive: true)) {
          if (file is File) {
            try {
              file.deleteSync();
              count++;
            } catch (_) {}
          }
        }
      }

      int stagingCount = 0;
      try {
        final extDir = Directory('/storage/emulated/0/Android/data/com.sovereigntagger/files');
        if (extDir.existsSync()) {
          for (var entity in extDir.listSync(recursive: true, followLinks: false)) {
            if (entity is File) {
              try {
                entity.deleteSync();
                stagingCount++;
              } catch (_) {}
            }
          }
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() => _cacheStatus = "Aggressive GC Complete. Purged $count Cache + $stagingCount Staging Files. Python Kernel Untouched.");
    } catch (e) {
      if (!mounted) return;
      setState(() => _cacheStatus = "ERR: Purge Fault: $e");
    }
  }

  void _applyUpdaterPayload(Map<String, dynamic> data, {bool fromUpdateAction = false}) {
    _bundledYtDlpVersion = (data['bundled_version'] ?? '').toString();
    _activeYtDlpVersion = (data['active_version'] ?? '').toString();
    _activeYtDlpSource = (data['active_source'] ?? '').toString();
    _pendingYtDlpVersion = (data['pending_version'] ?? '').toString();
    _restartRequiredForUpdate = data['restart_required'] == true;
    _recoveryRequiredForUpdate = data['recovery_required'] == true;
    _rolledBackFromVersion = (data['rolled_back_from'] ?? '').toString();
    _overlayLastError = (data['last_error'] ?? '').toString();

    if (fromUpdateAction) return;

    if (_recoveryRequiredForUpdate) {
      final errDetail = _overlayLastError.isNotEmpty
          ? _overlayLastError
          : 'Overlay recovery required';
      _updateStatus =
          "RECOVERY REQUIRED: $errDetail. Backup retained; retry after resolving the storage fault.";
    } else if (_rolledBackFromVersion.isNotEmpty) {
      final errDetail = _overlayLastError.isNotEmpty
          ? _overlayLastError
          : 'Restored prior runtime';
      _updateStatus = "ROLLED BACK FROM $_rolledBackFromVersion: $errDetail";
    } else if (_restartRequiredForUpdate && _pendingYtDlpVersion.isNotEmpty) {
      _updateStatus =
          "RESTART REQUIRED TO ACTIVATE YT-DLP $_pendingYtDlpVersion.";
    } else if (_activeYtDlpVersion.isNotEmpty) {
      final srcLabel = _activeYtDlpSource.isEmpty
          ? 'UNKNOWN'
          : _activeYtDlpSource.toUpperCase();
      _updateStatus = "Core Engine Ready ($srcLabel $_activeYtDlpVersion).";
    }
  }

  Future<void> _loadUpdaterStatus() async {
    try {
      final result = await const MethodChannel('com.sovereign.tagger/ytdlp')
          .invokeMethod('getUpdaterStatus');
      if (!mounted || result == null) return;
      final decoded = jsonDecode(result.toString());
      if (decoded is! Map<String, dynamic>) return;
      setState(() {
        _applyUpdaterPayload(decoded);
      });
    } catch (_) {}
  }

  Future<void> _updateYtDlp() async {
    TapFeedback.machineTap();
    setState(() {
      _isUpdating = true;
      _updateStatus = "Initiating transactional yt-dlp overlay update...";
    });
    try {
      final result = await const MethodChannel('com.sovereign.tagger/ytdlp').invokeMethod('updateCore');
      if (!mounted) return;
      final decoded = jsonDecode(result.toString());
      if (decoded is! Map<String, dynamic>) {
        setState(() => _updateStatus = "ERR: Invalid updater response.");
        return;
      }
      setState(() {
        _applyUpdaterPayload(decoded, fromUpdateAction: true);
        if (decoded['status'] == 'success') {
          _updateStatus = (decoded['message'] ?? 'Update staged.').toString();
        } else if (decoded['recovery_required'] == true) {
          _updateStatus =
              "RECOVERY REQUIRED: ${decoded['message']}. Backup retained; retry after resolving the storage fault.";
        } else {
          _updateStatus = "ERR: Update Failed: ${decoded['message'].toString()}";
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _updateStatus = "ERR: Update Fault: $e");
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _probeFfmpegKernel() async {
    TapFeedback.machineTap();
    setState(() {
      _isProbing = true;
      _probeReport = "Probing FFmpeg Kernel...";
    });
    await Future.delayed(const Duration(milliseconds: 50));
    if (!mounted) return;
    try {
      final version = FFmpegKitExtended.getFFmpegVersion();
      final filters = FFmpegKitExtended.getRegisteredFilters();
      final libs = FFmpegKitExtended.getExternalLibraries();
      final buildDate = FFmpegKitExtended.getBuildDate();

      final filterCount = RegExp(r'\S+').allMatches(filters).length;
      final lowerFilters = filters.toLowerCase();
      final lowerLibs = libs.toLowerCase();

      String verdict;
      if (lowerFilters.contains('whisper')) {
        verdict = "WHISPER SURFACE: DETECTED — transcribe op wireable";
      } else if (lowerLibs.contains('whisper')) {
        verdict = "WHISPER: lib linked but NOT exposed as filter — needs plugin route";
      } else {
        verdict = "WHISPER: NOT PRESENT in this build";
      }

      final proLibs = <String>['rubberband', 'soxr', 'x264', 'x265', 'vpx', 'opus', 'chromaprint', 'vidstab']
          .where((l) => lowerLibs.contains(l))
          .toList();

      setState(() => _probeReport = "FFmpeg $version (built $buildDate)\n"
          "Filters registered: $filterCount\n"
          "$verdict\n"
          "Pro libs: ${proLibs.isEmpty ? '(none matched)' : proLibs.join(', ')}");
    } catch (e) {
      if (!mounted) return;
      setState(() => _probeReport = "ERR: Probe Fault: $e");
    } finally {
      if (mounted) setState(() => _isProbing = false);
    }
  }

  Future<void> _whisperDocs() async {
    TapFeedback.machineTap();
    setState(() {
      _isProbing = true;
      _probeReport = "Pulling on-device whisper filter documentation...";
    });
    await Future.delayed(const Duration(milliseconds: 50));
    if (!mounted) return;
    try {
      final docsSession = await FFmpegExecutor.execute('-hide_banner -h filter=whisper');
      final docs = docsSession.getOutput() ?? "";
      if (!mounted) return;
      setState(() => _probeReport = docs.isEmpty
          ? "(no docs returned — check logcat for filter errors)"
          : docs);
    } catch (e) {
      if (!mounted) return;
      setState(() => _probeReport = "ERR: Docs Fault: $e");
    } finally {
      if (mounted) setState(() => _isProbing = false);
    }
  }

  Future<void> _backupAll() async {
    TapFeedback.machineTap();
    if (!await BiometricGate.authorize('AUTHORIZE BACKUP')) return;
    if (!mounted) return;
    setState(() { _isBackingUp = true; _backupStatus = "Collecting kernel state..."; });
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final backup = <String, dynamic>{
        'version': 2,
        'timestamp': DateTime.now().toIso8601String(),
        'settings': {
          'acr_host': prefs.getString('acr_host') ?? "",
          'crossfade_duration': prefs.getDouble('crossfade_duration') ?? 0.0,
          'gapless_enabled': prefs.getBool('gapless_enabled') ?? true,
          'accent_color': prefs.getInt('accent_color') ?? 0xFFFF003C,
          'fx_backdrop_enabled': prefs.getBool('fx_backdrop_enabled') ?? true,
          'fx_backdrop_intensity': prefs.getDouble('fx_backdrop_intensity') ?? 0.90,
        },
        'eq_presets': <String, double>{},
        'playlists': <String, dynamic>{},
      };
      

      for (int i = 0; i < 15; i++) {
        final val = prefs.getDouble('eq15_band_$i');
        if (val != null) (backup['eq_presets'] as Map)['band_$i'] = val;
      }
      

      final queueJson = prefs.getString('persist_queue');
      if (queueJson != null) {
        final queue = Map<String, dynamic>.from(jsonDecode(queueJson) as Map);
        final posJson = prefs.getString('persist_queue_pos');
        if (posJson != null) queue.addAll(Map<String, dynamic>.from(jsonDecode(posJson) as Map));
        backup['playlists']['persist_queue'] = queue;
      }

      backup.addAll(await buildVaultBackupPayload());
      final provenance = await BuildProvenance.load();
      backup['manifest'] = buildVaultBackupManifest(
        backup,
        appVersion: provenance?.versionName ?? 'unknown',
        createdAt: backup['timestamp'] as String?,
      );
      
      final passphrase = await _promptPassphrase(
        title: 'FULL VAULT BACKUP',
        description: 'ENTER A PASSPHRASE FOR PORTABLE AES-256-GCM ENCRYPTION, OR LEAVE EMPTY TO LOCK TO THIS DEVICE VIA ANDROID KEYSTORE.',
        confirmText: 'BACKUP',
        allowEmpty: true,
      );
      if (passphrase == null) {
        if (!mounted) return;
        setState(() => _backupStatus = "Backup canceled.");
        return;
      }
      final encryptedData = await _encrypt(jsonEncode(backup), passphrase: passphrase);
      final encryptedBytes = utf8.encode(encryptedData).length;
      final requiredBytes = backupFreeSpaceRequiredBytes(encryptedBytes);
      int? freeBytes;
      try {
        freeBytes = await StorageClient.getFreeSpaceBytes(path: 'external');
      } catch (e) {
        if (!mounted) return;
        setState(() => _backupStatus = 'ERR: Free-space check failed: $e');
        return;
      }
      if (freeBytes == null || freeBytes < requiredBytes) {
        if (!mounted) return;
        setState(() => _backupStatus = 'ERR: Not enough free space for backup: need $requiredBytes bytes, have ${freeBytes ?? 0}.');
        return;
      }
      final fileName = await const MethodChannel('com.sovereign.tagger/storage').invokeMethod<String>('exportConfig', {'data': encryptedData});

      if (!mounted) return;
      if (fileName != null && fileName.isNotEmpty) {
        final mode = passphrase.isNotEmpty ? 'PORTABLE PASSPHRASE' : 'ANDROID KEYSTORE';
        setState(() => _backupStatus = "BACKUP COMPLETE ✓\nAES-256-GCM ($mode) written to Downloads/$fileName.");
      } else {
        setState(() => _backupStatus = "ERR: Backup write failed.");
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _backupStatus = "ERR: Backup Fault: $e");
    } finally {
      if (mounted) setState(() => _isBackingUp = false);
    }
  }

  Future<Map<String, dynamic>?> _pickAndDecryptBackup(String action) async {
    final picked = await FilePicker.pickFile(type: FileType.any);
    if (picked == null || picked.path == null) return null;
    final file = File(picked.path!);
    final encryptedData = (await file.readAsString()).trim();
    String? passphrase;
    if (encryptedData.startsWith('SOV2:P:') || (encryptedData.startsWith('SOV2:') && !encryptedData.startsWith('SOV2:K:'))) {
      if (!mounted) return null;
      passphrase = await _promptPassphrase(
        title: 'AUTHENTICATION REQUIRED',
        description: 'ENTER THE PASSPHRASE USED TO ENCRYPT THIS FULL BACKUP BINARY.',
        confirmText: action,
        allowEmpty: false,
      );
      if (passphrase == null) return null;
    }
    final decrypted = await _decrypt(encryptedData, passphrase: passphrase);
    return jsonDecode(decrypted) as Map<String, dynamic>;
  }

  Future<void> _verifyBackupFile() async {
    TapFeedback.machineTap();
    if (!await BiometricGate.authorize('AUTHORIZE VERIFY')) return;
    if (!mounted) return;
    setState(() { _isVerifying = true; _backupStatus = "Select backup binary to verify..."; });
    try {
      final backup = await _pickAndDecryptBackup('VERIFY');
      if (backup == null) {
        if (!mounted) return;
        setState(() => _backupStatus = "Verify canceled.");
        return;
      }
      final result = await checkVaultBackupIntegrity(
        backup,
        percent: 25,
        onProgress: (progress) {
          if (!mounted) return;
          setState(() => _backupStatus = "VERIFYING... ${(progress.fraction * 100).toStringAsFixed(0)}% (${progress.checkedStores}/${progress.totalStores} stores, ${progress.checkedBytes}/${progress.sampleBytes} bytes)");
        },
      );
      if (!mounted) return;
      if (!result.ran) {
        setState(() => _backupStatus = "ERR: Verify refused - ${result.error}");
        return;
      }
      if (result.passed) {
        setState(() => _backupStatus = "VERIFY COMPLETE ✓\n${result.checkedStores} store(s) sampled at ${result.percent}% (${result.checkedBytes} bytes) - digests match.");
      } else {
        final bad = result.outcomes.where((o) => o.isFailure).map((o) => o.display).join('; ');
        setState(() => _backupStatus = "ERR: VERIFY FAILED - $bad\nChecked ${result.checkedBytes}/${result.sampleBytes} bytes at ${result.percent}%.");
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _backupStatus = "ERR: Verify Fault: $e");
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  Future<void> _restoreAll() async {
    TapFeedback.machineTap();
    if (!await BiometricGate.authorize('AUTHORIZE RESTORE')) return;
    if (!mounted) return;
    setState(() { _isRestoring = true; _backupStatus = "Select backup binary..."; });
    try {
      final backup = await _pickAndDecryptBackup('RESTORE');
      if (backup == null) {
        if (!mounted) return;
        setState(() => _backupStatus = "Restore canceled.");
        return;
      }
      
      final backupVersion = backup['version'];
      if (!isSupportedBackupVersion(backupVersion)) {
        if (!mounted) return;
        setState(() => _backupStatus = "ERR: Unsupported backup version.");
        return;
      }
      
      final prefs = await SharedPreferences.getInstance();
      final result = await runStagedBackupRestore(
        backup,
        backupVersion: backupVersion,
        prefs: prefs,
      );
      await FeedbackSettings.load(prefs);
      final accent = prefs.getInt('accent_color');
      if (accent != null) SovereignState.accentColor.value = Color(accent);
      if (!mounted) return;
      _loadKeys();
      if (result.succeeded) {
        final retained = result.journalRetained
            ? '\nRollback journal could not be removed: ${result.journalPath}'
            : '';
        final notes = result.warnings.isEmpty
            ? ''
            : '\nNote: ${result.warnings.join(' ')}';
        setState(() => _backupStatus = "RESTORE COMPLETE ✓\n${result.restored.join(' + ')} restored.$retained$notes Restart recommended.");
      } else if (result.rolledBack) {
        final rollbackNote = result.rollbackErrors.isEmpty
            ? 'Prior state restored.'
            : 'Rollback had errors: ${result.rollbackErrors.join('; ')}';
        final perStore = result.storeOutcomes.isEmpty
            ? ''
            : '\nPer-store: ${result.storeOutcomes.map((o) => o.display).join('; ')}';
        setState(() => _backupStatus = "ERR: Restore failed — $rollbackNote\nFailed: ${result.failed.join('; ')}$perStore\nPrior-state journal retained at ${result.journalPath}");
      } else {
        final perStore = result.storeOutcomes.isEmpty
            ? ''
            : '\nPer-store: ${result.storeOutcomes.map((o) => o.display).join('; ')}';
        setState(() => _backupStatus = "ERR: Restore refused — nothing was written.\n${result.failed.join('; ')}$perStore");
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _backupStatus = "ERR: Restore Fault: $e");
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  Future<void> _recoverRetainedJournal() async {
    TapFeedback.machineTap();
    if (!await BiometricGate.authorize('AUTHORIZE JOURNAL RECOVERY')) return;
    if (!mounted) return;
    setState(() { _isRecoveringJournal = true; _backupStatus = "Checking for a retained restore journal..."; });
    try {
      final prefs = await SharedPreferences.getInstance();
      final docsDir = Directory(await StorageClient.documentsDir());
      final recovery = await recoverRetainedJournalIfPresent(
        prefs: prefs,
        docsDir: docsDir,
      );
      if (!mounted) return;
      if (!recovery.journalFound) {
        setState(() => _backupStatus = "No retained restore journal found — nothing to recover.");
        return;
      }
      await FeedbackSettings.load(prefs);
      final accent = prefs.getInt('accent_color');
      if (accent != null) SovereignState.accentColor.value = Color(accent);
      if (!mounted) return;
      _loadKeys();
      if (recovery.errors.isEmpty) {
        setState(() => _backupStatus = "RETAINED JOURNAL RECOVERED ✓\nPre-restore settings and vault indexes restored. PARTIAL BY DESIGN: secrets (API keys / tokens) are never written to the journal, so re-enter any missing credentials. Restart recommended.");
      } else {
        setState(() => _backupStatus = "ERR: Retained journal recovery had errors: ${recovery.errors.join('; ')}\nJournal kept in place for a manual retry.");
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _backupStatus = "ERR: Journal recovery fault: $e");
    } finally {
      if (mounted) setState(() => _isRecoveringJournal = false);
    }
  }

  Future<void> _loadPendingRecoveries() async {
    setState(() => _isLoadingRecoveries = true);
    try {
      final list = await StorageClient.recoverPendingOverwrites();
      if (!mounted) return;
      setState(() {
        _pendingRecoveries = list;
        SovereignState.pendingRecoveriesCount.value = list.length;
        if (_recoveryStatus.startsWith('RECOVERY SCAN FAILED')) _recoveryStatus = '';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _recoveryStatus = 'RECOVERY SCAN FAILED: $error';
        SovereignState.pendingRecoveriesCount.value = -1;
      });
    } finally {
      if (mounted) setState(() => _isLoadingRecoveries = false);
    }
  }

  Future<void> _restorePendingMedia(String backupPath) async {
    TapFeedback.machineTap();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.black,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: SovereignState.accentColor.value),
          borderRadius: BorderRadius.zero,
        ),
        title: Text('RESTORE ORIGINAL MEDIA', style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 13, color: SovereignState.accentColor.value)),
        content: const Text('THIS WILL WRITE THE PRE-OVERWRITE BACKUP DIRECTLY BACK TO MEDIASTORE AND VERIFY BYTE-FOR-BYTE VIA SHA-256 HASH.', style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('CANCEL', style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white38)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('RESTORE', style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.greenAccent)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() {
      _isLoadingRecoveries = true;
      _recoveryStatus = "Restoring & verifying SHA-256...";
    });
    try {
      final res = await StorageClient.restorePendingOverwrite(backupPath);
      await _loadPendingRecoveries();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('> RESTORE VERIFIED: ${res['displayName'] ?? res['uri']} (${res['bytes']} bytes, SHA-256 match).', style: const TextStyle(fontFamily: 'ShareTechMono')),
          backgroundColor: Colors.black,
          shape: const RoundedRectangleBorder(side: BorderSide(color: Colors.greenAccent)),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('> ERR: RESTORE FAILED: $e', style: const TextStyle(fontFamily: 'ShareTechMono')),
          backgroundColor: Colors.black,
          shape: const RoundedRectangleBorder(side: BorderSide(color: Colors.redAccent)),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoadingRecoveries = false);
    }
  }

  Future<void> _discardPendingMedia(String backupPath) async {
    TapFeedback.machineTap();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.black,
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: Colors.redAccent),
          borderRadius: BorderRadius.zero,
        ),
        title: const Text('DISCARD RECOVERY BACKUP', style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 13, color: Colors.redAccent)),
        content: const Text('ARE YOU SURE? THIS PURGES THE BACKUP FILE PERMANENTLY. ANY PRESERVED ORIGINAL BYTES WILL BE LOST.', style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('CANCEL', style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white38)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('DISCARD', style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final ok = await StorageClient.discardPendingOverwrite(backupPath);
      await _loadPendingRecoveries();
      if (!mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('> RECOVERY BACKUP PURGED.', style: TextStyle(fontFamily: 'ShareTechMono')),
            backgroundColor: Colors.black,
            shape: RoundedRectangleBorder(side: BorderSide(color: Colors.redAccent)),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('> ERR: DISCARD INCOMPLETE — UNABLE TO PURGE ALL VAULT FILES.', style: TextStyle(fontFamily: 'ShareTechMono')),
            backgroundColor: Colors.black,
            shape: RoundedRectangleBorder(side: BorderSide(color: Colors.redAccent)),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('> ERR: DISCARD FAILED: $e', style: const TextStyle(fontFamily: 'ShareTechMono')),
          backgroundColor: Colors.black,
          shape: const RoundedRectangleBorder(side: BorderSide(color: Colors.redAccent)),
        ),
      );
    }
  }

  Future<void> _runSecuritySelfTest() async {
    TapFeedback.machineTap();
    setState(() {
      _isSelfTesting = true;
      _selfTestReport = "EXECUTING NATIVE SECURITY & INTEGRITY SELF-TEST...";
    });
    try {
      final res = await StorageClient.runNativeSecuritySelfTest();
      if (!mounted) return;
      final allPassed = res['all_passed'] == true;
      final summary = [
        "ENVELOPE FORMAT: ${res['format_correct'] == true ? 'PASS' : 'FAIL'}",
        "PASSPHRASE ROUNDTRIP: ${res['roundtrip_passphrase'] == true ? 'PASS' : 'FAIL'}",
        "TAMPER RESISTANCE: ${res['tamper_resistance'] == true ? 'PASS' : 'FAIL'}",
        "MIN ITERATIONS (1k): ${res['min_iterations_enforced'] == true ? 'PASS' : 'FAIL'}",
        "MAX ITERATIONS (2M): ${res['max_iterations_enforced'] == true ? 'PASS' : 'FAIL'}",
        "PATH CONFINEMENT: ${res['path_traversal_confinement'] == true ? 'PASS' : 'FAIL'}",
        "DISCARD CLEANUP: ${res['discard_cleanup_success'] == true ? 'PASS' : 'FAIL'}",
        "DISCARD ATOMICITY: ${res['discard_atomic_success'] == true ? 'PASS' : 'FAIL'}",
        "OVERALL RESULT: ${allPassed ? 'ALL ASSERTIONS PASSED ✓' : 'SELF-TEST FAILED ✗'}",
      ].join('\n');
      setState(() => _selfTestReport = summary);
    } catch (e) {
      if (!mounted) return;
      setState(() => _selfTestReport = "ERR: SELF-TEST FAULT: $e");
    } finally {
      if (mounted) setState(() => _isSelfTesting = false);
    }
  }

  Widget _buildCrashRecoveryVault(Color themeColor) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        border: Border.all(
          color: _pendingRecoveries.isNotEmpty ? Colors.amberAccent : themeColor.withValues(alpha: 0.5),
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.restore_page,
                color: _pendingRecoveries.isNotEmpty ? Colors.amberAccent : themeColor,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "> CRASH RECOVERY VAULT [${_pendingRecoveries.length} PENDING]",
                  style: TextStyle(
                    fontFamily: 'ShareTechMono',
                    fontWeight: FontWeight.bold,
                    color: _pendingRecoveries.isNotEmpty ? Colors.amberAccent : Colors.white,
                    fontSize: 13,
                  ),
                ),
              ),
              IconButton(
                icon: _isLoadingRecoveries
                    ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: themeColor))
                    : Icon(Icons.refresh, size: 18, color: themeColor),
                onPressed: _isLoadingRecoveries ? null : _loadPendingRecoveries,
                tooltip: 'Refresh Recovery Vault',
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (_pendingRecoveries.isEmpty)
            Text(
              _recoveryStatus.startsWith('RECOVERY SCAN FAILED')
                  ? 'RECOVERY STATUS UNKNOWN — SCAN FAILED. RETRY BEFORE EDITING MEDIA.'
                  : 'NO INTERRUPTED WRITE-BACKS. ALL MEDIASTORE OVERWRITES WERE VERIFIED OR CLEANED UP.',
              style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.white38),
            )
          else ...[
            const Text(
              "CRITICAL: UNCOMMITTED OVERWRITE BACKUPS DETECTED. PRE-OVERWRITE BYTES WERE PRESERVED AND CAN BE RESTORED TO MEDIASTORE WITH FULL SHA-256 INTEGRITY VERIFICATION.",
              style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.amberAccent),
            ),
            const SizedBox(height: 12),
            ..._pendingRecoveries.map((item) {
              final path = item['backupPath'] ?? '';
              final name = item['backupName'] ?? path.split('/').last;
              final uri = item['uri'] ?? 'UNKNOWN URI';
              final size = item['size'] ?? '0';
              final sha256 = item['sha256'] ?? '';
              final status = item['status'] ?? 'PENDING';
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  border: Border.all(color: Colors.white24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "DESTINATION: $uri",
                      style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.white70),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "SIZE: $size BYTES",
                      style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.white38),
                    ),
                    if (sha256.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        "SHA-256: ${sha256.length > 20 ? '${sha256.substring(0, 16)}...' : sha256}",
                        style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 9, color: Colors.cyanAccent),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            "STATUS: $status",
                            style: TextStyle(
                              fontFamily: 'ShareTechMono',
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: status == 'COMMITTED_PRE_CLEANUP'
                                  ? Colors.greenAccent
                                  : (status == 'DESTINATION_HASH_UNVERIFIED'
                                      ? Colors.redAccent
                                      : Colors.amberAccent),
                            ),
                          ),
                        ),
                        if (status == 'COMMITTED_PRE_CLEANUP')
                          OutlinedButton(
                            onPressed: () => _discardPendingMedia(path),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.greenAccent),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            ),
                            child: const Text('PURGE (LANDED)', style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.greenAccent)),
                          )
                        else ...[
                          OutlinedButton(
                            onPressed: () => _discardPendingMedia(path),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.redAccent),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            ),
                            child: const Text('DISCARD', style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.redAccent)),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () => _restorePendingMedia(path),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.greenAccent),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            ),
                            child: const Text('RESTORE', style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
          if (_recoveryStatus.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text("> $_recoveryStatus", textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'VT323', fontSize: 14, color: Colors.amberAccent)),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _isSelfTesting ? null : _runSecuritySelfTest,
            icon: _isSelfTesting
                ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: themeColor))
                : Icon(Icons.security, size: 16, color: themeColor),
            label: Text(
              _isSelfTesting ? 'RUNNING SECURITY AUDIT...' : 'RUN SECURITY & INTEGRITY SELF-TEST',
              style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: themeColor),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: themeColor.withValues(alpha: 0.6)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
          if (_selfTestReport.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                border: Border.all(color: _selfTestReport.contains('ALL ASSERTIONS PASSED') ? Colors.greenAccent : Colors.redAccent),
              ),
              child: Text(
                _selfTestReport,
                style: TextStyle(
                  fontFamily: 'ShareTechMono',
                  fontSize: 10,
                  color: _selfTestReport.contains('ALL ASSERTIONS PASSED') ? Colors.greenAccent : Colors.redAccent,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _runDoctor() async {
    TapFeedback.machineTap();
    setState(() {
      _doctorState = const DoctorChecking();
    });
    try {
      const yc = MethodChannel('com.sovereign.tagger/ytdlp');
      final lastErr = _updateStatus.contains("ERR") ? _updateStatus : "";
      final result = await yc.invokeMethod('runDoctor', {'errorLog': lastErr});
      if (!mounted) return;
      final data = jsonDecode(result.toString());
      if (!mounted) return;
      if (data['status'] == 'success') {
        final hits = (data['hits'] as List).cast<Map<String, dynamic>>();
        for (final hit in hits) {
          DoctorPatchId.fromValue(hit['patch_id'] as String);
        }
        final prefs = await SharedPreferences.getInstance();
        if (!mounted) return;
        final failedKeys = SecretStore.bootSweepFailures(prefs);
        if (failedKeys.isNotEmpty &&
            !hits.any(
              (hit) =>
                  hit['patch_id'] ==
                  DoctorPatchId.secretStoreBootSweepFailed.value,
            )) {
          hits.add(<String, dynamic>{
            'patch_id': DoctorPatchId.secretStoreBootSweepFailed.value,
            'field': 'secret_store.boot_sweep',
            'file': 'lib/core/secret_store.dart',
            'hotfix': <String>[
              'Boot sweep failed for: ${failedKeys.join(', ')}. Restart the app to re-run the boot sweep; if the same key fails on every boot, the encrypted-vault write for that key is failing - delete the legacy plaintext value for that key from SharedPreferences and re-enter the credential in Settings so it lands in the encrypted vault',
            ],
          });
        }
        final inventory = (data['inventory'] as List)
            .map<String>((e) => "${e['file']} ${e['bytes']}b")
            .toList();
        setState(
          () => _doctorState = DoctorReady(
            hits: hits,
            ytdlpVersion: data['ytdlp_version'] as String,
            registrySize: data['registry_size'] as int,
            inventory: inventory,
            hint: data['hint'] as String?,
          ),
        );
      } else {
        setState(
          () => _doctorState = DoctorFailed(
            msg: (data['message'] as String?) ?? 'Unknown doctor error',
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _doctorState = DoctorFailed(msg: 'Doctor Fault: $e'));
    }
  }

  String _doctorHitsText(List<Map<String, dynamic>> hits) {
    if (hits.isEmpty) return "(none — core likely current)";
    return hits
        .map(
          (hit) =>
              "- ${DoctorPatchId.fromValue(hit['patch_id'] as String).label} (${hit['file']}): ${hit['hotfix']}",
        )
        .join("\n");
  }

  void _pickColor(BuildContext context, Color currentColor) {
    Color pickerColor = currentColor;
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.black,
          title: Text("SELECT ACCENT COLOR", style: TextStyle(fontFamily: 'ShareTechMono', color: currentColor)),
          content: SingleChildScrollView(
            child: ColorPicker(
              pickerColor: pickerColor,
              onColorChanged: (Color color) {
                pickerColor = color;
              },
              pickerAreaHeightPercent: 0.8,
              enableAlpha: false,
              displayThumbColor: true,
              paletteType: PaletteType.hsvWithHue,
            ),
          ),
          actions: [
            TextButton(
              child: const Text("CANCEL", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54)),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: currentColor, foregroundColor: Colors.black),
              child: const Text("APPLY TO THE MACHINE", style: TextStyle(fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold)),
              onPressed: () {
                SovereignState.accentColor.value = pickerColor;
                SharedPreferences.getInstance().then((prefs) {
                  prefs.setInt('accent_color', pickerColor.toARGB32());
                });
                Navigator.of(dialogContext).pop();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _geniusKeyCtrl.dispose();
    _acrHostCtrl.dispose();
    _acrKeyCtrl.dispose();
    _acrSecretCtrl.dispose();
    _hfTokenCtrl.dispose();
    _pcloudClientIdCtrl.dispose();
    _pcloudRootCtrl.dispose();
    _pcloudCacheCtrl.dispose();
    _pcloudTokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _downloadEmbeddingGemma() async {
    TapFeedback.machineTap();
    final token = _hfTokenCtrl.text.trim();
    final prefs = await SharedPreferences.getInstance();
    await SecretStore.write(prefs, 'hf_token', token);
    if (!mounted) return;
    final ok = ModelLifecycle.instance.state.value.filesReady
        ? !(await ModelLifecycle.instance.verifyLiveInference()).startsWith('ERR')
        : await ModelLifecycle.instance.downloadAndActivate(hfToken: token);
    if (!mounted) return;
    final statusMsg = ModelLifecycle.instance.state.value.statusText;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('> $statusMsg', style: const TextStyle(fontFamily: 'ShareTechMono')),
        backgroundColor: Colors.black,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: ok ? Colors.greenAccent : Colors.redAccent),
        ),
      ),
    );
  }

  Future<void> _loadWhisperStatus() async {
    var ready = false;
    try {
      ready = await WhisperModel.isReady();
    } catch (_) {
      ready = false;
    }
    if (!mounted) return;
    setState(() {
      _whisperReady = ready;
      _whisperStatus = ready ? 'INSTALLED — OFFLINE FALLBACK READY' : 'NOT INSTALLED — OFFLINE FALLBACK UNAVAILABLE';
    });
  }

  Future<void> _downloadWhisper() async {
    TapFeedback.machineTap();
    if (_whisperDownloading) {
      _whisperCancelRequested = true;
      await WhisperModel.cancelPrepare();
      return;
    }
    setState(() {
      _whisperDownloading = true;
      _whisperProgress = 0.0;
      _whisperStatus = 'DOWNLOADING WHISPER MODEL...';
    });
    var lastReported = 0.0;
    var lastStage = '';
    var ok = false;
    var message = '';
    try {
      await WhisperModel.ensure(
        onProgress: (stage, progress) {
          if (!mounted) return;
          if (stage != lastStage || (progress - lastReported).abs() >= 0.01 || progress >= 1.0) {
            lastStage = stage;
            lastReported = progress;
            setState(() {
              _whisperProgress = progress;
              _whisperStatus = stage.toUpperCase();
            });
          }
        },
      );
      ok = true;
      message = 'WHISPER MODEL READY — OFFLINE FALLBACK ENABLED';
    } catch (e) {
      ok = false;
      message = _whisperCancelRequested ? 'WHISPER DOWNLOAD CANCELED' : 'WHISPER DOWNLOAD FAILED: $e';
    }
    if (!mounted) return;
    final wasCancel = _whisperCancelRequested;
    setState(() {
      _whisperDownloading = false;
      _whisperCancelRequested = false;
      _whisperReady = ok;
      _whisperStatus = ok ? 'INSTALLED — OFFLINE FALLBACK READY' : message;
      if (ok) _whisperProgress = 1.0;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('> $message', style: const TextStyle(fontFamily: 'ShareTechMono')),
        backgroundColor: Colors.black,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: ok ? Colors.greenAccent : (wasCancel ? Colors.amberAccent : Colors.redAccent)),
        ),
      ),
    );
  }

  Future<void> _importEmbeddingFile({required bool isTokenizer}) async {
    TapFeedback.machineTap();
    final picked = await FilePicker.pickFile(type: FileType.any);
    if (!mounted || picked == null || picked.path == null) return;
    await ModelLifecycle.instance.importLocalFile(
      path: picked.path!,
      isTokenizer: isTokenizer,
    );
  }

  Future<void> _rebuildVectorIndex() async {
    TapFeedback.machineTap();
    if (GhostVectorIndex.instance.state.value.isIndexing) {
      GhostVectorIndex.instance.cancelIndexing();
      return;
    }
    try {
      final rows = await StorageClient.queryAudio();
      if (!mounted) return;
      final tracks = rows
          .map(LibTrack.fromMap)
          .where((t) => t.path.isNotEmpty)
          .map(
            (t) => GhostTrack(
              path: t.path,
              title: t.title,
              artist: t.artist,
              album: t.album,
              trackNo: t.track,
              discNo: t.disc,
            ),
          )
          .toList();
      await GhostVectorIndex.instance.ensureIndexed(
        tracks,
        forceRebuild: true,
        readEmbeddedLyrics: true,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('> ERR: VECTOR INDEX FAULT: $e', style: const TextStyle(fontFamily: 'ShareTechMono')),
          backgroundColor: Colors.black,
          shape: const RoundedRectangleBorder(side: BorderSide(color: Colors.redAccent)),
        ),
      );
    }
  }

  Widget _buildWhisperCard() {
    final badgeColor = _whisperReady ? Colors.greenAccent : Colors.amberAccent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Expanded(
              child: Text(
                '> WHISPER OFFLINE FALLBACK [141 MB]',
                style: TextStyle(
                  fontFamily: 'ShareTechMono',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.greenAccent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'OFFLINE SPEECH-TO-TEXT FALLBACK WHEN WHISTLE FAILS. THE 141 MB GGML-BASE.EN MODEL IS NOT BUNDLED WITH THE APK — DOWNLOAD IT HERE ONCE, OR LET THE VOICE FALLBACK FETCH IT ON DEMAND.',
          style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54, fontSize: 11),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.85),
            border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.mic, color: Colors.greenAccent, size: 18),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'WHISPER GGML-BASE.EN',
                      style: TextStyle(
                        fontFamily: 'ShareTechMono',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.14),
                      border: Border.all(color: badgeColor.withValues(alpha: 0.7)),
                    ),
                    child: Text(
                      _whisperReady ? 'READY' : 'NOT INSTALLED',
                      style: TextStyle(
                        fontFamily: 'ShareTechMono',
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: badgeColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '> $_whisperStatus',
                style: const TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 14,
                  color: Colors.white70,
                ),
              ),
              if (_whisperDownloading) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: _whisperProgress > 0 ? _whisperProgress : null,
                  minHeight: 4,
                  backgroundColor: Colors.white12,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.greenAccent),
                ),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const ValueKey('settings_whisper_action'),
                onPressed: _downloadWhisper,
                icon: _whisperDownloading
                    ? const Icon(Icons.close, color: Colors.redAccent, size: 16)
                    : const Icon(Icons.cloud_download, color: Colors.greenAccent, size: 16),
                label: Text(
                  _whisperDownloading
                      ? 'CANCEL DOWNLOAD'
                      : (_whisperReady ? 'VERIFY WHISPER MODEL' : 'DOWNLOAD WHISPER (~141 MB)'),
                  style: TextStyle(
                    fontFamily: 'ShareTechMono',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _whisperDownloading ? Colors.redAccent : Colors.greenAccent,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: _whisperDownloading ? Colors.redAccent : Colors.greenAccent),
                  backgroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmbeddingGemmaCard(Color themeColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          onTap: () => _openRegistration(EmbeddingModel.repoUrl),
          child: const Row(
            children: [
              Expanded(
                child: Text(
                  "> GHOSTBRAIN EMBEDDINGGEMMA [256-D AI]",
                  style: TextStyle(
                    fontFamily: 'ShareTechMono',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.cyanAccent,
                  ),
                ),
              ),
              SizedBox(width: 8),
              Icon(Icons.open_in_new, size: 15, color: Colors.cyanAccent),
            ],
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          "GOOGLE AI EDGE LITERT 256-D MATRYOSHKA SEMANTIC ROUTER + OFFLINE LIBRARY & LRC LYRIC VECTOR SEARCH. WEIGHTS LIVE OUTSIDE APK (0 MB BLOAT) AND AUTO-UNLOAD ON IDLE/LOW RAM.",
          style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54, fontSize: 11),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.85),
            border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ValueListenableBuilder<EmbeddingRuntimeState>(
                valueListenable: ModelLifecycle.instance.state,
                builder: (context, rt, _) {
                  final badgeColor = rt.loaded
                      ? Colors.greenAccent
                      : (rt.filesReady ? Colors.cyanAccent : Colors.amberAccent);
                  final badgeLabel = rt.loaded
                      ? "LITE-RT ACTIVE"
                      : (rt.filesReady ? "STANDBY" : "FALLBACK 256-D");
                  final isErr = rt.statusText.startsWith('ERR') ||
                      rt.statusText.contains('HTTP') ||
                      rt.statusText.contains('failed');
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.psychology, color: Colors.cyanAccent, size: 18),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              "EMBEDDINGGEMMA-300M KERNEL",
                              style: TextStyle(
                                fontFamily: 'ShareTechMono',
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.14),
                              border: Border.all(color: badgeColor.withValues(alpha: 0.7)),
                            ),
                            child: Text(
                              badgeLabel,
                              style: TextStyle(
                                fontFamily: 'ShareTechMono',
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: badgeColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (rt.totalRamMb > 0) ...[
                        const SizedBox(height: 6),
                        Text(
                          "DEVICE RAM: ${rt.availRamMb} MB FREE / ${rt.totalRamMb} MB TOTAL${rt.lowMemory ? ' [LOW MEMORY GUARD]' : ''}",
                          style: TextStyle(
                            fontFamily: 'ShareTechMono',
                            fontSize: 10,
                            color: rt.lowMemory ? Colors.redAccent : Colors.white38,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        "> ${rt.statusText}",
                        style: TextStyle(
                          fontFamily: 'VT323',
                          fontSize: 14,
                          color: isErr ? Colors.redAccent : Colors.white70,
                        ),
                      ),
                      if (rt.isDownloading) ...[
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: rt.progress > 0 ? rt.progress : null,
                          minHeight: 4,
                          backgroundColor: Colors.white12,
                          valueColor: const AlwaysStoppedAnimation<Color>(Colors.cyanAccent),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: _hfTokenCtrl,
                        obscureText: true,
                        style: const TextStyle(fontFamily: 'ShareTechMono', color: Colors.cyanAccent, fontSize: 12),
                        decoration: InputDecoration(
                          labelText: 'HF READ TOKEN (OPTIONAL — AUTO-MIRROR WORKS WITHOUT TOKEN)',
                          labelStyle: const TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54, fontSize: 10),
                          isDense: true,
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.cyanAccent.withValues(alpha: 0.3)),
                          ),
                          focusedBorder: const OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.cyanAccent),
                          ),
                          filled: true,
                          fillColor: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _openRegistration(EmbeddingModel.repoUrl),
                              child: const Text(
                                "[1. ACCEPT HF GEMMA LICENSE ↗]",
                                style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.cyanAccent),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _openRegistration(EmbeddingModel.hfTokensUrl),
                            child: const Text(
                              "[2. GET HF READ TOKEN ↗]",
                              style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.cyanAccent),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: rt.isDownloading
                            ? () => ModelLifecycle.instance.cancelDownload()
                            : (rt.isBusy ? null : _downloadEmbeddingGemma),
                        icon: rt.isDownloading
                            ? const Icon(Icons.close, color: Colors.redAccent, size: 16)
                            : (rt.isBusy
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.cyanAccent),
                                  )
                                : const Icon(Icons.cloud_download, color: Colors.cyanAccent, size: 16)),
                        label: Text(
                          rt.isDownloading
                              ? "CANCEL DOWNLOAD"
                              : (rt.filesReady ? "VERIFY / ACTIVATE GEMMA" : "DOWNLOAD GEMMA-300M (~184 MB)"),
                          style: TextStyle(
                            fontFamily: 'ShareTechMono',
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: rt.isDownloading ? Colors.redAccent : Colors.cyanAccent,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: rt.isDownloading ? Colors.redAccent : Colors.cyanAccent),
                          backgroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: rt.isBusy ? null : () => _importEmbeddingFile(isTokenizer: false),
                              icon: const Icon(Icons.folder_open, color: Colors.amberAccent, size: 15),
                              label: const Text(
                                "IMPORT .TFLITE",
                                style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.amberAccent),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: Colors.amberAccent.withValues(alpha: 0.7)),
                                backgroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: rt.isBusy ? null : () => _importEmbeddingFile(isTokenizer: true),
                              icon: const Icon(Icons.translate, color: Colors.amberAccent, size: 15),
                              label: const Text(
                                "IMPORT TOKENIZER",
                                style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.amberAccent),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: Colors.amberAccent.withValues(alpha: 0.7)),
                                backgroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (rt.filesReady) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: rt.isBusy ? null : _downloadEmbeddingGemma,
                            icon: const Icon(Icons.verified_outlined, color: Colors.cyanAccent, size: 15),
                            label: const Text(
                              "TEST LIVE 256-D INFERENCE",
                              style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.cyanAccent),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: Colors.cyanAccent.withValues(alpha: 0.7)),
                              backgroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: rt.isBusy
                                    ? null
                                    : () => rt.loaded
                                        ? ModelLifecycle.instance.unloadFromRam()
                                        : ModelLifecycle.instance.loadIntoRam(),
                                icon: Icon(
                                  rt.loaded ? Icons.memory : Icons.bolt,
                                  color: rt.loaded ? Colors.orangeAccent : Colors.greenAccent,
                                  size: 15,
                                ),
                                label: Text(
                                  rt.loaded ? "UNLOAD RAM" : "LOAD IN RAM",
                                  style: TextStyle(
                                    fontFamily: 'ShareTechMono',
                                    fontSize: 11,
                                    color: rt.loaded ? Colors.orangeAccent : Colors.greenAccent,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: rt.loaded ? Colors.orangeAccent : Colors.greenAccent),
                                  backgroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: rt.isBusy ? null : () => ModelLifecycle.instance.deleteWeights(),
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 15),
                                label: const Text(
                                  "DELETE WEIGHTS",
                                  style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.redAccent),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.7)),
                                  backgroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  );
                },
              ),
              const Divider(color: Colors.white24, height: 24),
              ValueListenableBuilder<GhostVectorIndexState>(
                valueListenable: GhostVectorIndex.instance.state,
                builder: (context, idx, _) {
                  final isGemmaIdx = idx.engineId == EmbeddingGemmaService.nativeEngineId;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.hub, color: themeColor, size: 17),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              "LIBRARY + LRC VECTOR INDEX",
                              style: TextStyle(
                                fontFamily: 'ShareTechMono',
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Text(
                            isGemmaIdx ? "GEMMA 256-D" : "N-GRAM 256-D",
                            style: TextStyle(
                              fontFamily: 'ShareTechMono',
                              fontSize: 10,
                              color: isGemmaIdx ? Colors.cyanAccent : Colors.white54,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "> ${idx.statusText}",
                        style: const TextStyle(fontFamily: 'VT323', fontSize: 14, color: Colors.white70),
                      ),
                      if (idx.isIndexing) ...[
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: idx.progress > 0 ? idx.progress : null,
                          minHeight: 4,
                          backgroundColor: Colors.white12,
                          valueColor: AlwaysStoppedAnimation<Color>(themeColor),
                        ),
                      ],
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _rebuildVectorIndex,
                        icon: Icon(
                          idx.isIndexing ? Icons.close : Icons.radar,
                          color: idx.isIndexing ? Colors.redAccent : themeColor,
                          size: 16,
                        ),
                        label: Text(
                          idx.isIndexing ? "CANCEL VECTOR INDEXING" : "INDEX LIBRARY + LRC LYRICS",
                          style: TextStyle(
                            fontFamily: 'ShareTechMono',
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: idx.isIndexing ? Colors.redAccent : themeColor,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: idx.isIndexing ? Colors.redAccent : themeColor),
                          backgroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openRegistration(String url) async {
    TapFeedback.machineTap();
    try {
      await const MethodChannel('com.sovereign.tagger/storage').invokeMethod('openUrl', {'url': url});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('> LAUNCHED REGISTRATION PAGE.', style: TextStyle(fontFamily: 'ShareTechMono')), backgroundColor: Colors.black, shape: RoundedRectangleBorder(side: BorderSide(color: Colors.cyanAccent))));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ERR: BROWSER FAULT — OPEN MANUALLY.', style: TextStyle(fontFamily: 'ShareTechMono')), backgroundColor: Colors.black, shape: RoundedRectangleBorder(side: BorderSide(color: Colors.redAccent))));
    }
  }

  Widget _buildSettingsField(TextEditingController controller, String label, Color accentColor) {
    final sensitive = identical(controller, _geniusKeyCtrl) ||
        identical(controller, _acrKeyCtrl) ||
        identical(controller, _acrSecretCtrl) ||
        identical(controller, _hfTokenCtrl);
    return TextField(
      controller: controller,
      obscureText: sensitive,
      enableSuggestions: !sensitive,
      autocorrect: !sensitive, 
      style: TextStyle(fontFamily: 'ShareTechMono', color: accentColor),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54),
        enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: accentColor.withValues(alpha: 0.3))),
        focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: accentColor)),
        filled: true,
        fillColor: Colors.black,
      )
    );
  }

  Widget _buildPcloudDropdown<T>({
    required String label,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required void Function(T? value) onChanged,
  }) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54),
        enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.cyanAccent.withValues(alpha: 0.3))),
        focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: Colors.cyanAccent)),
        filled: true,
        fillColor: Colors.black,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      child: DropdownButton<T>(
        value: value,
        items: items,
        onChanged: onChanged,
        isExpanded: true,
        underline: const SizedBox.shrink(),
        dropdownColor: Colors.black,
        iconEnabledColor: Colors.cyanAccent,
        style: const TextStyle(fontFamily: 'ShareTechMono', color: Colors.cyanAccent),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Color>(
      valueListenable: SovereignState.accentColor,
      builder: (context, themeColor, child) {
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            elevation: 0,
            leading: IconButton(icon: Icon(Icons.arrow_back, color: themeColor), onPressed: () => Navigator.pop(context)),
            title: Text("UNIVERSAL KERNEL PREFERENCES", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 16, fontWeight: FontWeight.bold, color: themeColor)),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1.0),
              child: Container(color: themeColor.withValues(alpha: 0.3), height: 1.0),
            ),
            actions: [
              IconButton(icon: const Icon(Icons.file_download, color: Colors.cyanAccent), tooltip: "MANUAL IMPORT .BIN", onPressed: _importConfig),
              IconButton(icon: const Icon(Icons.file_upload, color: Colors.cyanAccent), tooltip: "EXPORT .BIN TO DOWNLOADS (AES-256-GCM)", onPressed: _exportConfig),
            ],
          ),
          body: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: CyberBackdrop(
                  accentColor: themeColor,
                  variant: BackdropVariant.generic,
                  intensity: 0.80,
                ),
              ),
              SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text("> UI PREFERENCES", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 16, fontWeight: FontWeight.bold, color: themeColor)),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text("SYSTEM ACCENT COLOR", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white)),
                  subtitle: const Text("Tap to modify global Machine theme", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54, fontSize: 12)),
                  trailing: Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(color: themeColor, shape: BoxShape.circle, border: Border.all(color: Colors.white24)),
                  ),
                  onTap: () => _pickColor(context, themeColor),
                ),

                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.82),
                    border: Border.all(color: themeColor.withValues(alpha: 0.5)),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.blur_on, color: themeColor, size: 18),
                          const SizedBox(width: 8),
                          const Expanded(child: Text("FEEDBACK MATRIX", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white))),
                        ],
                      ),
                      const Text("Global interaction FX. Combinations welcome.", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 9, color: Colors.white38)),
                      const SizedBox(height: 4),
                      ValueListenableBuilder<bool>(
                        valueListenable: FeedbackSettings.sound,
                        builder: (context, v, _) => SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text("SOUND FX", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 12, color: Colors.white70)),
                          subtitle: const Text("button clicks + boops", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.white38)),
                          value: v,
                          activeThumbColor: themeColor,
                          onChanged: (x) => FeedbackSettings.setSound(x),
                        ),
                      ),
                      ValueListenableBuilder<bool>(
                        valueListenable: FeedbackSettings.haptics,
                        builder: (context, v, _) => SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text("HAPTICS", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 12, color: Colors.white70)),
                          subtitle: const Text("vibration on actions + completions", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.white38)),
                          value: v,
                          activeThumbColor: themeColor,
                          onChanged: (x) => FeedbackSettings.setHaptics(x),
                        ),
                      ),
                      const Divider(color: Colors.white12, height: 16),
                      const Padding(padding: EdgeInsets.only(left: 4), child: Text("VISUAL LAYERS", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white38))),
                      ValueListenableBuilder<bool>(
                        valueListenable: FeedbackSettings.burst,
                        builder: (context, v, _) => SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text("PARTICLE BURST", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 12, color: Colors.white70)),
                          value: v,
                          activeThumbColor: themeColor,
                          onChanged: (x) => FeedbackSettings.setBurst(x),
                        ),
                      ),
                      ValueListenableBuilder<bool>(
                        valueListenable: FeedbackSettings.ring,
                        builder: (context, v, _) => SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text("SHOCKWAVE RING", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 12, color: Colors.white70)),
                          value: v,
                          activeThumbColor: themeColor,
                          onChanged: (x) => FeedbackSettings.setRing(x),
                        ),
                      ),
                      ValueListenableBuilder<bool>(
                        valueListenable: FeedbackSettings.pulse,
                        builder: (context, v, _) => SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text("SCALE PULSE", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 12, color: Colors.white70)),
                          value: v,
                          activeThumbColor: themeColor,
                          onChanged: (x) => FeedbackSettings.setPulse(x),
                        ),
                      ),
                      const Divider(color: Colors.white12, height: 16),
                      ValueListenableBuilder<bool>(
                        valueListenable: FeedbackSettings.backdrop,
                        builder: (context, v, _) => SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text("ANIMATED CYBER BACKDROP", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 12, color: Colors.white70)),
                          subtitle: const Text("themed cyberpunk scene art + live GPU shader", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.white38)),
                          value: v,
                          activeThumbColor: themeColor,
                          onChanged: (x) => FeedbackSettings.setBackdrop(x),
                        ),
                      ),
                      ValueListenableBuilder<double>(
                        valueListenable: FeedbackSettings.backdropIntensity,
                        builder: (context, intensity, _) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("BACKDROP INTENSITY", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.white70)),
                                Text("${(intensity * 100).round()}%", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: themeColor)),
                              ],
                            ),
                            Slider(
                              value: intensity.clamp(0.20, 1.50),
                              min: 0.20,
                              max: 1.50,
                              divisions: 26,
                              activeColor: themeColor,
                              inactiveColor: Colors.white24,
                              onChanged: (val) => FeedbackSettings.setBackdropIntensity(val, persist: false),
                              onChangeEnd: (val) => FeedbackSettings.setBackdropIntensity(val, persist: true),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  ),
                ),

                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.82),
                    border: Border.all(color: themeColor.withValues(alpha: 0.5)),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.headphones, color: themeColor, size: 18),
                            const SizedBox(width: 8),
                            const Expanded(child: Text("HEADSET", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white))),
                          ],
                        ),
                        const Text("Wired + Bluetooth route behavior.", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 9, color: Colors.white38)),
                        const SizedBox(height: 4),
                        ValueListenableBuilder<bool>(
                          valueListenable: AudioService.autoResumeOnReconnect,
                          builder: (context, v, _) => SwitchListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: const Text("AUTO-RESUME ON RECONNECT", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 12, color: Colors.white70)),
                            subtitle: const Text("resume when headphones plug back in, only if unplugging paused playback", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.white38)),
                            value: v,
                            activeThumbColor: themeColor,
                            onChanged: (x) => AudioService.setAutoResumeOnReconnect(x),
                          ),
                        ),
                        ValueListenableBuilder<bool>(
                          valueListenable: AudioService.multiPressMapping,
                          builder: (context, v, _) => SwitchListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: const Text("TRIPLE PRESS = NEXT, DOUBLE = PREVIOUS", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 12, color: Colors.white70)),
                            subtitle: const Text("headset button: 1 press play/pause, 2 previous, 3 next; single press waits a beat to count", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.white38)),
                            value: v,
                            activeThumbColor: themeColor,
                            onChanged: (x) => AudioService.setMultiPressMapping(x),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                GestureDetector(
                  onTap: () => _openRegistration('https://genius.com/api-clients'),
                  child: const Row(
                    children: [
                      Text("> GENIUS API [LYRICS & ART SPIDER]", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.amberAccent)),
                      SizedBox(width: 8),
                      Icon(Icons.open_in_new, size: 15, color: Colors.amberAccent),
                    ],
                  ),
                ),
                const Text("tap the title to open the Genius registration page", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.white38)),
                const SizedBox(height: 12),
                _buildSettingsField(_geniusKeyCtrl, 'CLIENT ACCESS TOKEN', Colors.amberAccent),
                
                const SizedBox(height: 32),
                
                GestureDetector(
                  onTap: () => _openRegistration('https://console.acrcloud.com/'),
                  child: const Row(
                    children: [
                      Text("> ACRCLOUD [AUDIO FINGERPRINTING]", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                      SizedBox(width: 8),
                      Icon(Icons.open_in_new, size: 15, color: Colors.blueAccent),
                    ],
                  ),
                ),
                const Text("tap the title to open the ACRCloud console", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.white38)),
                const SizedBox(height: 12),
                _buildSettingsField(_acrHostCtrl, 'HOST (E.G. IDENTIFY-EU-WEST-1.ACRCLOUD.COM)', Colors.blueAccent),
                const SizedBox(height: 12),
                _buildSettingsField(_acrKeyCtrl, 'ACCESS KEY', Colors.blueAccent),
                const SizedBox(height: 12),
                _buildSettingsField(_acrSecretCtrl, 'ACCESS SECRET', Colors.blueAccent),

                const SizedBox(height: 32),

                GestureDetector(
                  onTap: () => _openRegistration('https://docs.pcloud.com/methods/oauth_2.0/authorize.html'),
                  child: const Row(
                    children: [
                      Text("> PCLOUD [CLOUD MUSIC]", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.cyanAccent)),
                      SizedBox(width: 8),
                      Icon(Icons.open_in_new, size: 15, color: Colors.cyanAccent),
                    ],
                  ),
                ),
                const Text("tap the title to open the pCloud OAuth docs", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.white38)),
                const SizedBox(height: 8),
                const Text("YOU NEED A PCLOUD OAUTH APP FIRST — PCLOUD PAUSED SELF-SERVICE REGISTRATION, SO ASK PCLOUD SUPPORT TO PROVISION ONE. NOTHING HERE WORKS UNTIL THEN. THE SIGN-IN TOKEN STAYS ON THIS DEVICE ONLY AND IS NEVER INCLUDED IN THE .BIN VAULT BACKUP.", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.white54)),
                const SizedBox(height: 12),
                ValueListenableBuilder<bool>(
                  valueListenable: CloudSettings.isConnected,
                  builder: (context, connected, _) {
                    return Text(connected ? '> CONNECTED — REGION ${CloudSettings.apiHostLabel.value}' : '> NOT CONNECTED', style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 12, fontWeight: FontWeight.bold, color: connected ? Colors.greenAccent : Colors.redAccent));
                  },
                ),
                if (_pcloudStatus.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text('> $_pcloudStatus', style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.white70)),
                ],
                const SizedBox(height: 12),
                _buildSettingsField(_pcloudClientIdCtrl, 'OAUTH CLIENT ID', Colors.cyanAccent),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pcloudBusy ? null : _connectPcloud,
                        icon: _pcloudBusy ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.cyanAccent)) : const Icon(Icons.cloud, color: Colors.cyanAccent),
                        label: Text(_pcloudBusy ? 'WAITING FOR SIGN-IN...' : 'CONNECT PCLOUD', style: const TextStyle(fontFamily: 'ShareTechMono', color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.cyanAccent), backgroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pcloudBusy ? null : _disconnectPcloud,
                        icon: const Icon(Icons.cloud_off, color: Colors.redAccent),
                        label: const Text('DISCONNECT', style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.redAccent, fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.redAccent), backgroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildPcloudDropdown<String>(
                  label: 'SIGN-IN REGION',
                  value: _pcloudAuthHost,
                  items: const [
                    DropdownMenuItem(value: 'my.pcloud.com', child: Text('US — MY.PCLOUD.COM', style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white))),
                    DropdownMenuItem(value: 'e.pcloud.com', child: Text('EU — E.PCLOUD.COM', style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white))),
                  ],
                  onChanged: (value) => setState(() => _pcloudAuthHost = value ?? CloudSettings.authorizeHostUs),
                ),
                const SizedBox(height: 12),
                _buildSettingsField(_pcloudRootCtrl, 'MUSIC ROOT FOLDER (E.G. / OR /MUSIC)', Colors.cyanAccent),
                const SizedBox(height: 12),
                _buildPcloudDropdown<CloudScope>(
                  label: 'SCOPE',
                  value: _pcloudScope,
                  items: const [
                    DropdownMenuItem(value: CloudScope.appFolder, child: Text('APP FOLDER ONLY', style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white))),
                    DropdownMenuItem(value: CloudScope.wholeDrive, child: Text('WHOLE DRIVE', style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white))),
                  ],
                  onChanged: (value) => setState(() => _pcloudScope = value ?? CloudScope.appFolder),
                ),
                const SizedBox(height: 6),
                const Text('the scope is granted by your pCloud app — this only picks the music root shown in the Library', style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.white38)),
                const SizedBox(height: 12),
                _buildPcloudDropdown<CloudPlaybackPolicy>(
                  label: 'PLAYBACK',
                  value: _pcloudPolicy,
                  items: const [
                    DropdownMenuItem(value: CloudPlaybackPolicy.streamByDefault, child: Text('STREAM BY DEFAULT', style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white))),
                    DropdownMenuItem(value: CloudPlaybackPolicy.downloadByDefault, child: Text('DOWNLOAD BY DEFAULT', style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white))),
                  ],
                  onChanged: (value) => setState(() => _pcloudPolicy = value ?? CloudPlaybackPolicy.streamByDefault),
                ),
                const SizedBox(height: 12),
                _buildSettingsField(_pcloudCacheCtrl, 'OFFLINE CACHE SIZE (MB, DEFAULT 1024)', Colors.cyanAccent),
                const SizedBox(height: 12),
                _buildSettingsField(_pcloudTokenCtrl, 'PASTE RETURN LINK OR TOKEN (FALLBACK ONLY)', Colors.cyanAccent),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _savePastedToken,
                  icon: const Icon(Icons.paste, color: Colors.cyanAccent),
                  label: const Text('SAVE PASTED SIGN-IN', style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.cyanAccent), backgroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 12)),
                ),

                const SizedBox(height: 32),

                CyberTapFeedback(
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveKeys,
                    icon: const Icon(Icons.save, color: Colors.black),
                    label: const Text("WRITE TO KERNEL", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: themeColor,
                      disabledBackgroundColor: themeColor.withValues(alpha: 0.2),
                    ),
                  ),
                ),
                
                const SizedBox(height: 48),
                const Divider(color: Colors.white24),
                const SizedBox(height: 24),
                
                const Text("> CORE ENGINE MAINTENANCE", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.orangeAccent)),
                const SizedBox(height: 8),
                const Text("YT-DLP UPDATES STAGE INTO A VERIFIED WRITABLE OVERLAY AND ACTIVATE ON THE NEXT APP RESTART. FAILED ACTIVATIONS ROLL BACK AUTOMATICALLY.", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54, fontSize: 11)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12.0),
                  decoration: BoxDecoration(color: Colors.black, border: Border.all(color: Colors.orangeAccent.withValues(alpha: 0.45))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "BUNDLED YT-DLP: ${_bundledYtDlpVersion.isEmpty ? 'UNKNOWN' : _bundledYtDlpVersion}",
                        style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.white70),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "ACTIVE YT-DLP: ${_activeYtDlpVersion.isEmpty ? 'UNKNOWN' : _activeYtDlpVersion} (${_activeYtDlpSource.isEmpty ? 'UNKNOWN' : _activeYtDlpSource.toUpperCase()})",
                        style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.cyanAccent),
                      ),
                      if (_restartRequiredForUpdate && _pendingYtDlpVersion.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          "PENDING OVERLAY: $_pendingYtDlpVersion — RESTART REQUIRED TO ACTIVATE",
                          style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.amberAccent, fontWeight: FontWeight.bold),
                        ),
                      ],
                      if (_recoveryRequiredForUpdate) ...[
                        const SizedBox(height: 4),
                        const Text(
                          "STATE: RECOVERY REQUIRED",
                          style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.redAccent, fontWeight: FontWeight.bold),
                        ),
                      ] else if (_rolledBackFromVersion.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          "ROLLBACK NOTICE: REVERTED FROM $_rolledBackFromVersion",
                          style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.amberAccent),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const ValueKey('settings_check_ytdlp_update'),
                  onPressed: _isUpdating ? null : _updateYtDlp,
                  icon: _isUpdating
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.orangeAccent))
                      : const Icon(Icons.security_update_warning, color: Colors.orangeAccent),
                  label: Text(_isUpdating ? "UPDATING CORE ENGINE..." : "CHECK FOR YT-DLP UPDATE", style: const TextStyle(fontFamily: 'ShareTechMono', color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.orangeAccent), backgroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 16)),
                ),
                const SizedBox(height: 8),
                Text("> $_updateStatus", textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'VT323', fontSize: 14, color: Colors.white70)),
                const SizedBox(height: 10),
                const Text(
                  "APK-MANAGED DEPENDENCIES: MUTAGEN AND LYRICSGENIUS ARE UPGRADED WITH A NEW APK BUILD.",
                  style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.white54),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(color: Colors.black, border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.4))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Row(
                          children: [
                            const Icon(Icons.medical_services, color: Colors.cyanAccent, size: 18),
                            const SizedBox(width: 8),
                            const Expanded(child: Text("ON-BOARD PYTHON DOCTOR", style: TextStyle(fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold, color: Colors.cyanAccent))),
                            TextButton(
                              key: const ValueKey('settings_reset_frame_baseline'),
                              onPressed: _doctorState is DoctorChecking
                                  ? null
                                  : () {
                                      FrameTelemetry.instance.reset();
                                      _runDoctor();
                                    },
                              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                              child: const Text("RESET FRAME BASELINE", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.cyanAccent)),
                            ),
                            OutlinedButton(
                              key: const ValueKey('settings_diagnose'),
                              onPressed: _doctorState is DoctorChecking ? null : _runDoctor,
                              style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.cyanAccent), padding: const EdgeInsets.symmetric(horizontal: 12)),
                              child: switch (_doctorState) {
                                DoctorChecking() => const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.cyanAccent)),
                                _ => const Text("DIAGNOSE", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.cyanAccent)),
                              },
                            ),
                          ],
                        ),
                      ),
                      if (_doctorState case final DoctorState state) ...[
                        const Divider(color: Colors.white12, height: 1),
                        Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Text(
                            switch (state) {
                              DoctorChecking() => "Running on-board python doctor...",
                              DoctorReady(
                                :final hits,
                                :final ytdlpVersion,
                                :final registrySize,
                                :final inventory,
                                :final hint,
                              ) =>
                                "yt-dlp $ytdlpVersion\nRegistry $registrySize rules\nHits:\n${_doctorHitsText(hits)}\nInventory: ${inventory.join(", ")}\n\nHint: $hint\n\nFrame baseline (since boot):\n${FrameTelemetry.instance.summary()}",
                              DoctorFailed(:final msg) => "ERR: $msg",
                            },
                            style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.white70, height: 1.4),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text("DART SPIDER (EXPERIMENTAL)", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 12, color: Colors.white70)),
                  subtitle: const Text("route metadata + lyrics through the pure-Dart cascade instead of the Python spider", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: Colors.white38)),
                  value: _dartSpider,
                  activeThumbColor: themeColor,
                  onChanged: (x) async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('dart_spider', x);
                    if (!mounted) return;
                    setState(() => _dartSpider = x);
                  },
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(color: Colors.black, border: Border.all(color: themeColor.withValues(alpha: 0.5))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Row(
                          children: [
                            Icon(Icons.memory, color: themeColor, size: 18),
                            const SizedBox(width: 8),
                            const Expanded(child: Text("FFMPEG KERNEL PROBE", style: TextStyle(fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold, color: Colors.white70))),
                            OutlinedButton(
                              onPressed: _isProbing ? null : _probeFfmpegKernel,
                              style: OutlinedButton.styleFrom(side: BorderSide(color: themeColor), padding: const EdgeInsets.symmetric(horizontal: 12)),
                              child: _isProbing
                                  ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: themeColor))
                                  : Text("PROBE", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: themeColor)),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: _isProbing ? null : _whisperDocs,
                              style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.greenAccent), padding: const EdgeInsets.symmetric(horizontal: 12)),
                              child: const Text("DOCS", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.greenAccent)),
                            ),
                          ],
                        ),
                      ),
                      if (_probeReport.isNotEmpty) ...[
                        const Divider(color: Colors.white12, height: 1),
                        Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Text(_probeReport, style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.white70, height: 1.4)),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(color: Colors.black, border: Border.all(color: themeColor.withValues(alpha: 0.5))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Padding(
                        padding: EdgeInsets.all(12.0),
                        child: Row(
                          children: [
                            Icon(Icons.fingerprint, color: Colors.cyanAccent, size: 18),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text("BUILD PROVENANCE",
                                  style: TextStyle(fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold, color: Colors.white70)),
                            ),
                          ],
                        ),
                      ),
                      const Divider(color: Colors.white12, height: 1),
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Text(
                          _provenance.isEmpty ? 'READING...' : _provenance,
                          style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.white70, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),
                
                const Text("> SYSTEM CACHE MAINTENANCE", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.redAccent)),
                const SizedBox(height: 8),
                const Text("ANDROID ISOLATES EDITED FILES IN AN INTERNAL CACHE. PURGE THIS REGULARLY TO FREE UP HARDWARE STORAGE.", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54, fontSize: 11)),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _purgeCache,
                  icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
                  label: const Text("PURGE INTERNAL CACHE", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.redAccent, fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.redAccent), backgroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 16)),
                ),
                const SizedBox(height: 8),
                Text("> $_cacheStatus", textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'VT323', fontSize: 14, color: Colors.white70)),
                const SizedBox(height: 48),
                const Divider(color: Colors.white24),
                const SizedBox(height: 24),

                _buildEmbeddingGemmaCard(themeColor),

                const SizedBox(height: 24),
                _buildWhisperCard(),

                const SizedBox(height: 40),
                const Divider(color: Colors.white24),
                const SizedBox(height: 24),

                const Text("> GHOST TUTORIAL", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.purpleAccent)),
                const SizedBox(height: 8),
                const Text("CYBERPUNK GHOST AVATAR TUTORIAL CHATBOT. CODE-DRAWN GLITCH GHOST WITH CONTEXTUAL HELP.", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54, fontSize: 11)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ValueListenableBuilder<bool>(
                        valueListenable: GhostSettings.visible,
                        builder: (context, v, _) => SwitchListTile(
                          title: const Text("GHOST VISIBLE", style: TextStyle(fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold, color: Colors.white70)),
                          subtitle: const Text("Show ghost avatar overlay", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white38, fontSize: 11)),
                          activeThumbColor: Colors.purpleAccent,
                          activeTrackColor: Colors.purpleAccent.withValues(alpha: 0.3),
                          value: v,
                          onChanged: (val) => GhostSettings.setVisible(val),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ValueListenableBuilder<bool>(
                        valueListenable: GhostSettings.autoExpand,
                        builder: (context, v, _) => SwitchListTile(
                          title: const Text("AUTO EXPAND", style: TextStyle(fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold, color: Colors.white70)),
                          subtitle: const Text("Auto-expand on first launch", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white38, fontSize: 11)),
                          activeThumbColor: Colors.purpleAccent,
                          activeTrackColor: Colors.purpleAccent.withValues(alpha: 0.3),
                          value: v,
                          onChanged: (val) => GhostSettings.setAutoExpand(val),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<bool>(
                  valueListenable: GhostSettings.reduceMotion,
                  builder: (context, v, _) => SwitchListTile(
                    title: const Text("REDUCE MOTION (GLOBAL)", style: TextStyle(fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold, color: Colors.white70)),
                    subtitle: const Text("Disables ghost glitch/wobble/scanlines — also ambient backdrop / rain effects", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white38, fontSize: 11)),
                    activeThumbColor: Colors.redAccent,
                    activeTrackColor: Colors.redAccent.withValues(alpha: 0.3),
                    value: v,
                    onChanged: (val) => GhostSettings.setReduceMotion(val),
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await GhostSettings.clearFirstLaunchComplete();
                    messenger.showSnackBar(const SnackBar(content: Text('> FIRST LAUNCH RESET. GHOST WILL RE-INTRODUCE ON NEXT START.', style: TextStyle(fontFamily: 'ShareTechMono')), backgroundColor: Colors.black, shape: RoundedRectangleBorder(side: BorderSide(color: Colors.purpleAccent))));
                  },
                  icon: const Icon(Icons.refresh, color: Colors.amberAccent),
                  label: const Text("RESET FIRST LAUNCH", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.amberAccent, fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.amberAccent), backgroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 16)),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<bool>(
                  valueListenable: GhostSettings.proactive,
                  builder: (context, v, _) => SwitchListTile(
                    title: const Text("PROACTIVE GHOST (OFF BY DEFAULT)", style: TextStyle(fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold, color: Colors.white70)),
                    subtitle: const Text("With chat open on Library or Sentinel, Ghost may offer one line per new scan or saved-file review. Never on boot, never a notification; music is not interrupted.", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white38, fontSize: 11)),
                    activeThumbColor: Colors.purpleAccent,
                    activeTrackColor: Colors.purpleAccent.withValues(alpha: 0.3),
                    value: v,
                    onChanged: (val) => GhostSettings.setProactive(val),
                  ),
                ),
                const SizedBox(height: 16),
                const GhostMemoryResetButton(),

                const SizedBox(height: 32),
                const Divider(color: Colors.white24),
                const SizedBox(height: 24),

                const Text("> BACKUP & RESTORE", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.greenAccent)),
                const SizedBox(height: 8),
                const Text("BACKUP VAULT SECURED WITH AES-256-GCM AUTHENTICATED ENCRYPTION.", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54, fontSize: 11)),
                const Text("INDEXES ONLY — SETTINGS, EQ, QUEUE AND VAULT INDEXES. MEDIA FILES ARE NOT INCLUDED.", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54, fontSize: 11)),
                const Text("A RESTORE INTERRUPTED BY A CRASH KEEPS ITS ROLLBACK JOURNAL — RECOVER IT HERE OR ON THE NEXT BOOT. JOURNAL RECOVERY IS PARTIAL BY DESIGN: SECRETS ARE NEVER STORED IN THE JOURNAL.", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54, fontSize: 11)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isBackingUp ? null : _backupAll,
                        icon: _isBackingUp
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.greenAccent))
                            : const Icon(Icons.backup, color: Colors.greenAccent),
                        label: const Text("BACKUP ALL", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.greenAccent), backgroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 16)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isRestoring ? null : _restoreAll,
                        icon: _isRestoring
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.amberAccent))
                            : const Icon(Icons.restore, color: Colors.amberAccent),
                        label: const Text("RESTORE ALL", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.amberAccent, fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.amberAccent), backgroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 16)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isVerifying ? null : _verifyBackupFile,
                        icon: _isVerifying
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.cyanAccent))
                            : const Icon(Icons.verified, color: Colors.cyanAccent),
                        label: const Text("VERIFY BACKUP (25% SAMPLE)", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.cyanAccent), backgroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 16)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isRecoveringJournal ? null : _recoverRetainedJournal,
                        icon: _isRecoveringJournal
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.amberAccent))
                            : const Icon(Icons.history, color: Colors.amberAccent),
                        label: const Text("RECOVER RETAINED JOURNAL", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.amberAccent, fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.amberAccent), backgroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 16)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text("> $_backupStatus", textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'VT323', fontSize: 14, color: Colors.white70)),

                const SizedBox(height: 24),
                _buildCrashRecoveryVault(themeColor),

                const SizedBox(height: 48),
              ],
            ),
              ),
            ],
          ),
        );
      }
    );
  }
}
