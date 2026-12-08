// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import '../core/tap_feedback.dart';
import '../core/cyber_tap_feedback.dart';
import '../core/forge_request.dart';
import '../core/forge_edit.dart';
import '../core/lrc.dart';
import '../core/metadata_sources.dart';
import '../core/sentinel_policy.dart';
import '../core/ghost_commands.dart';
import '../core/sentinel_scanner.dart';
import '../core/storage_client.dart';
import '../core/tag_io.dart';
import '../core/title_cleaner.dart';
import '../screens/main_shell.dart';
import '../screens/lyric_sync_screen.dart';
import '../screens/media_inspector_screen.dart';
import '../widgets/metadata_review_sheet.dart';
import 'tab_player.dart';

typedef ForgeGhostProposalSearch = Future<List<GhostProposal>> Function({
  required String path,
  required String displayName,
  required String album,
  required bool allowIndexing,
});

typedef ForgeTagReader = Future<Map<String, String>> Function(String path);

class TabForge extends StatefulWidget {
  final ForgeGhostProposalSearch? ghostProposalSearch;
  final bool Function()? ghostIndexWarm;
  final ForgeTagReader? tagReader;

  const TabForge({super.key, this.ghostProposalSearch, this.ghostIndexWarm, this.tagReader});

  static Map<String, String> filterMountPrefill({
    required Map<String, String> prefill,
    required Map<String, String> current,
    required Map<String, int> revisions,
    required Map<String, int> baseline,
  }) {
    final fields = <String, String>{};
    for (final e in prefill.entries) {
      final key = e.key;
      final value = e.value.trim();
      if (value.isEmpty) continue;
      if (!current.containsKey(key)) continue;
      if (revisions[key] != baseline[key]) continue;
      if (key == 'TITLE' || key == 'ARTIST') {
        if (SentinelPolicy.isUnusableName(current[key])) fields[key] = value;
      } else if ((current[key] ?? '').trim().isEmpty) {
        fields[key] = value;
      }
    }
    return fields;
  }

  @override
  State<TabForge> createState() => _TabForgeState();
}

class _TabForgeState extends State<TabForge> {
  static const List<(String, String)> _fieldSpec = [
    ('TITLE', 'TITLE'),
    ('ARTIST', 'ARTIST'),
    ('ALBUM', 'ALBUM'),
    ('ALBUM_ARTIST', 'ALBUM ARTIST'),
    ('YEAR', 'YEAR'),
    ('GENRE', 'GENRE'),
    ('TRACK', 'TRACK NO.'),
    ('TRACK_TOTAL', 'OF'),
    ('DISC_NO', 'DISC NO.'),
    ('DISC_TOTAL', 'OF'),
    ('COMPOSER', 'COMPOSER'),
    ('PRODUCER', 'PRODUCER'),
    ('LYRICS', 'LYRICS'),
    ('COMMENT', 'COMMENT'),
    ('LANGUAGE', 'LANGUAGE'),
    ('ENCODER', 'ENCODER'),
  ];

  final Map<String, TextEditingController> _ctrl = {for (final (k, _) in _fieldSpec) k: TextEditingController()};
  final Map<String, int> _fieldRevisions = {for (final (k, _) in _fieldSpec) k: 0};
  final TextEditingController _fileNameCtrl = TextEditingController();

  String _workingPath = "";
  bool _ownsWorkingCopy = false;
  String? _originUri;
  String _originalPath = "";
  String _originalDisplayName = "";
  ForgeOrigin? _origin;
  int _durationMs = 0;
  Map<String, String> _loadedTags = {};

  String _statusMessage = "System Idle. Mount Any Audio File, Or Send One Here From Grabber, Library Or Player.";
  bool _isProcessing = false;
  bool _dirty = false;
  bool _suppressDirty = false;
  bool _fileNameTouched = false;
  String _coverArtBase64 = "";
  Uint8List? _coverBytes;

  List<GhostProposal>? _ghostProposals;
  bool _ghostProposalsLoading = false;
  String _ghostProposalNote = "";
  int _mountGeneration = 0;
  int _ghostGeneration = 0;

  @override
  void initState() {
    super.initState();
    for (final e in _ctrl.entries) {
      e.value.addListener(() => _markDirty(e.key));
    }
    SovereignState.pendingForge.addListener(_onPendingRequest);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onPendingRequest());
  }

  @override
  void dispose() {
    _mountGeneration++;
    _ghostGeneration++;
    SovereignState.pendingForge.removeListener(_onPendingRequest);
    for (final c in _ctrl.values) {
      c.dispose();
    }
    _fileNameCtrl.dispose();
    super.dispose();
  }

  void _markDirty(String key) {
    if (_suppressDirty) return;
    _fieldRevisions[key] = _fieldRevisions[key]! + 1;
    if (_workingPath.isEmpty || _dirty) return;
    setState(() => _dirty = true);
  }

  String _v(String key) => _ctrl[key]!.text.trim();

  Future<Map<String, String>> _readTags(String path) => widget.tagReader?.call(path) ?? TagIO.read(path);

  bool _isCurrentMount(int generation) => mounted && generation == _mountGeneration;

  bool _isCurrentGhostTarget(int mountGeneration, int ghostGeneration, String workingPath) =>
      _isCurrentMount(mountGeneration) && ghostGeneration == _ghostGeneration && _workingPath == workingPath && workingPath.isNotEmpty;

  void _setStatus(String msg) {
    if (!mounted) return;
    setState(() => _statusMessage = msg);
  }

  void _onPendingRequest() {
    if (!mounted) return;
    final req = SovereignState.pendingForge.value;
    if (req == null) return;
    if (_isProcessing) {
      _setStatus("BUSY: Finish Or Eject The Current File First — The Handoff Is Queued.");
      return;
    }
    SovereignState.pendingForge.value = null;
    _mount(req).then((generation) async {
      if (generation == null || !_isCurrentMount(generation)) return;
      if (req.autoTask == ForgeAutoTask.searchMetadata && req.prefill.isEmpty) {
        await _searchMetadata();
      } else if (req.autoTask == ForgeAutoTask.findLyrics && (req.prefill['LYRICS'] ?? '').isEmpty) {
        await _findLyrics();
      } else if (req.autoTask == ForgeAutoTask.fullAutoTagAndLyrics) {
        if (req.prefill.isEmpty) await _searchMetadata();
        if (_isCurrentMount(generation) && (req.prefill['LYRICS'] ?? '').isEmpty && _v('LYRICS').isEmpty) await _findLyrics();
      } else if (req.autoTask == ForgeAutoTask.acrIdentify && req.prefill.isEmpty) {
        await _acrIdentify();
      }
    });
  }

  Future<bool> _confirm(String title, String body, String yes, {Color? yesColor}) async {
    final themeColor = SovereignState.accentColor.value;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: Colors.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6), side: BorderSide(color: themeColor)),
        title: Text(title, style: TextStyle(fontFamily: 'ShareTechMono', color: themeColor, fontWeight: FontWeight.bold)),
        content: Text(body, style: const TextStyle(fontFamily: 'ShareTechMono', color: Colors.white70, height: 1.4)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text("CANCEL", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: yesColor ?? themeColor, foregroundColor: Colors.black),
            onPressed: () => Navigator.pop(d, true),
            child: Text(yes, style: const TextStyle(fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _discardWorkingCopy() async {
    if (_workingPath.isNotEmpty && _ownsWorkingCopy) {
      try {
        final f = File(_workingPath);
        if (f.existsSync()) f.deleteSync();
      } catch (_) {}
    }
  }

  Future<int?> _mount(ForgeRequest req) async {
    if (!mounted) return null;
    if (_isProcessing) {
      _setStatus("BUSY: Finish Or Eject The Current File First — The Handoff Is Queued.");
      return null;
    }
    final previousGeneration = _mountGeneration;
    if (_dirty && _workingPath.isNotEmpty) {
      final discard = await _confirm("UNSAVED CHANGES", "The mounted file has edits that were not saved.\n\nDiscard them and mount the new file?", "DISCARD");
      if (!_isCurrentMount(previousGeneration)) return null;
      if (!discard || _isProcessing) return null;
    }
    if (!File(req.path).existsSync()) {
      _setStatus("ERR: File Not Found: ${req.path.split('/').last}");
      return null;
    }
    final generation = ++_mountGeneration;
    final mountRevisions = Map<String, int>.of(_fieldRevisions);
    _ghostGeneration++;
    setState(() {
      _isProcessing = true;
      _statusMessage = "Mounting ${req.path.split('/').last}...";
      _ghostProposals = null;
      _ghostProposalsLoading = false;
      _ghostProposalNote = "";
    });
    try {
      final previousWorking = _workingPath;
      final previousOwns = _ownsWorkingCopy;
      final staging = await StorageClient.isAppStaging(req.path);
      if (!_isCurrentMount(generation)) return null;
      String working;
      bool owns;
      if (staging) {
        working = req.path;
        owns = req.origin == ForgeOrigin.grabber || req.origin == ForgeOrigin.picked;
      } else {
        working = await StorageClient.copyToStaging(req.path);
        if (!_isCurrentMount(generation)) return null;
        owns = true;
      }
      String? originUri = req.originUri;
      if (originUri == null && req.origin != ForgeOrigin.grabber && !staging) {
        originUri = await StorageClient.resolveMediaUri(path: req.path);
        if (!_isCurrentMount(generation)) return null;
      }
      final tags = await _readTags(working);
      if (!_isCurrentMount(generation)) return null;
      _suppressDirty = true;
      setState(() {
        _workingPath = working;
        _ownsWorkingCopy = owns;
        _originUri = originUri;
        _origin = req.origin;
        _originalPath = staging ? "" : req.path;
        _originalDisplayName = req.path.split('/').last;
        _durationMs = int.tryParse(tags['DURATION_MS'] ?? '') ?? 0;
        _loadedTags = tags;
        for (final (k, _) in _fieldSpec) {
          _ctrl[k]!.text = tags[k] ?? "";
        }
        _setCover(tags['ARTWORK_BASE64'] ?? "");
        final prefill = TabForge.filterMountPrefill(
          prefill: req.prefill,
          current: {for (final (k, _) in _fieldSpec) k: _v(k)},
          revisions: _fieldRevisions,
          baseline: mountRevisions,
        );
        for (final e in prefill.entries) {
          _ctrl[e.key]!.text = e.value;
        }
        var prefillApplied = prefill.isNotEmpty;
        final coverPrefill = (req.prefill['ARTWORK_BASE64'] ?? '').trim();
        if (_coverArtBase64.isEmpty && coverPrefill.isNotEmpty) {
          _setCover(req.prefill['ARTWORK_BASE64']!);
          prefillApplied = true;
        }
        _fileNameCtrl.text = req.suggestedFileName ?? _originalDisplayName;
        _fileNameTouched = req.suggestedFileName != null;
        _dirty = prefillApplied;
        _isProcessing = false;
        _statusMessage = "Mounted: $_originalDisplayName\n${_originLabel()} • ${TitleCleaner.extensionOf(working).toUpperCase()}${TagIO.canWrite(working) ? '' : ' • TAGS NOT SUPPORTED FOR THIS FORMAT'}";
      });
      _suppressDirty = false;
      if (previousOwns && previousWorking.isNotEmpty && previousWorking != _workingPath) {
        try {
          final stale = File(previousWorking);
          if (stale.existsSync()) stale.deleteSync();
        } catch (_) {}
      }
      unawaited(_maybeFetchGhostProposals(allowIndexing: false));
      return generation;
    } catch (e) {
      _suppressDirty = false;
      if (!_isCurrentMount(generation)) return null;
      setState(() {
        _isProcessing = false;
        _statusMessage = "ERR: Mount Fault: $e";
      });
      return null;
    }
  }

  String _originLabel() {
    switch (_origin) {
      case ForgeOrigin.library:
      case ForgeOrigin.player:
        return _originUri != null ? "LIBRARY ORIGINAL (SAVE FIXES IT IN PLACE)" : "DEVICE FILE (SAVE ADDS A COPY TO MUSIC)";
      case ForgeOrigin.picked:
        return _originUri != null ? "PICKED ORIGINAL (SAVE FIXES IT IN PLACE)" : "PICKED FILE (SAVE ADDS A COPY TO MUSIC)";
      case ForgeOrigin.grabber:
        return "GRABBER DOWNLOAD (SAVE ADDS IT TO MUSIC)";
      case null:
        return "";
    }
  }

  void _setCover(String b64) {
    _coverArtBase64 = b64;
    try {
      _coverBytes = b64.isEmpty ? null : base64Decode(b64);
    } catch (_) {
      _coverArtBase64 = "";
      _coverBytes = null;
    }
  }

  Future<void> _pickFile() async {
    TapFeedback.machineTap();
    PlatformFile? file;
    try {
      file = await FilePicker.pickFile(type: FileType.audio);
    } on PlatformException catch (e) {
      _setStatus("ERR: File Picker Fault: ${e.message}");
      return;
    } catch (e) {
      _setStatus("ERR: File Picker Fault: $e");
      return;
    }
    if (file == null || file.path == null) return;
    String? originUri;
    final fileUriStr = file.uri.toString();
    if (fileUriStr.startsWith("content://")) {
      originUri = await StorageClient.resolveMediaUri(identifier: fileUriStr);
    }
    await _mount(ForgeRequest(path: file.path!, origin: ForgeOrigin.picked, originUri: originUri));
    if (mounted && originUri == null && _workingPath.isNotEmpty) {
      _setStatus("$_statusMessage\nNOTE: Original location unknown to Android — SAVE will add a fixed copy to Music. Use LIBRARY > EDIT IN FORGE to fix in place.");
    }
  }

  Future<void> _eject() async {
    TapFeedback.machineTap();
    final generation = _mountGeneration;
    if (_dirty) {
      final ok = await _confirm("EJECT WITHOUT SAVING?", "Unsaved edits will be lost. The original file is never touched by EJECT.", "EJECT");
      if (!ok) return;
    }
    if (!_isCurrentMount(generation) || _isProcessing) return;
    final ejectGeneration = ++_mountGeneration;
    _ghostGeneration++;
    await _discardWorkingCopy();
    if (!_isCurrentMount(ejectGeneration)) return;
    _suppressDirty = true;
    setState(() {
      _workingPath = "";
      _ownsWorkingCopy = false;
      _originUri = null;
      _originalPath = "";
      _originalDisplayName = "";
      _origin = null;
      _loadedTags = {};
      _ghostProposals = null;
      _ghostProposalsLoading = false;
      _ghostProposalNote = "";
      for (final c in _ctrl.values) {
        c.clear();
      }
      _fileNameCtrl.clear();
      _setCover("");
      _dirty = false;
      _statusMessage = "Media Ejected. Working Copy Purged. Original Untouched.";
    });
    _suppressDirty = false;
    _drainForgeQueue();
  }

  void _drainForgeQueue() {
    if (!mounted || _isProcessing) return;
    if (SovereignState.pendingForge.value != null) {
      _onPendingRequest();
      return;
    }
    if (SovereignState.forgeQueue.isNotEmpty) {
      SovereignState.pendingForge.value = SovereignState.forgeQueue.removeAt(0);
    }
  }

  void _resetForm() {
    for (final key in _fieldRevisions.keys) {
      _fieldRevisions[key] = _fieldRevisions[key]! + 1;
    }
    _suppressDirty = true;
    setState(() {
      for (final (k, _) in _fieldSpec) {
        _ctrl[k]!.text = _loadedTags[k] ?? "";
      }
      _setCover(_loadedTags['ARTWORK_BASE64'] ?? "");
      _dirty = false;
      _statusMessage = "Form Reset To The Tags Currently In The File.";
    });
    _suppressDirty = false;
  }

  Future<void> _stripToCore() async {
    final ok = await _confirm("STRIP TO CORE", "Clear every field except TITLE and ARTIST in the form?\n\nNothing is written until you press SAVE.", "STRIP");
    if (!ok || !mounted) return;
    setState(() {
      for (final (k, _) in _fieldSpec) {
        if (k != 'TITLE' && k != 'ARTIST') _ctrl[k]!.clear();
      }
      _setCover("");
      _dirty = true;
      _statusMessage = "Form Stripped To Title + Artist. Run SEARCH METADATA, Then SAVE.";
    });
  }

  Future<void> _clearForm() async {
    final ok = await _confirm("CLEAR ALL FIELDS", "Blank every field and the artwork in the form?\n\nSAVE afterwards would remove these tags from the file.", "CLEAR", yesColor: Colors.redAccent);
    if (!ok || !mounted) return;
    setState(() {
      for (final c in _ctrl.values) {
        c.clear();
      }
      _setCover("");
      _dirty = true;
      _statusMessage = "Form Cleared. Nothing Written Yet.";
    });
  }

  Future<void> _pickCoverArt() async {
    TapFeedback.machineTap();
    if (_isProcessing || _workingPath.isEmpty) return;
    PlatformFile? file;
    try {
      file = await FilePicker.pickFile(type: FileType.image);
    } on PlatformException catch (e) {
      _setStatus("ERR: Image Picker Fault: ${e.message}");
      return;
    }
    if (file == null || file.path == null) return;
    try {
      final bytes = await File(file.path!).readAsBytes();
      if (!mounted) return;
      setState(() {
        _coverArtBase64 = base64Encode(bytes);
        _coverBytes = bytes;
        _dirty = true;
        _statusMessage = "Artwork Loaded Into Form. SAVE To Embed It.";
      });
    } catch (e) {
      _setStatus("ERR: Cover Read Fault: $e");
    }
  }

  void _clearCoverArt() {
    setState(() {
      _setCover("");
      _dirty = true;
      _statusMessage = "Artwork Removed From Form. SAVE To Strip It From The File.";
    });
  }

  Map<String, String> _formMetadata() {
    final out = <String, String>{};
    for (final (k, _) in _fieldSpec) {
      out[k] = k == 'LYRICS' ? _ctrl[k]!.text.trim() : _v(k);
    }
    out['ARTWORK_BASE64'] = _coverArtBase64;
    return out;
  }

  void _applyToForm(Map<String, String> fields) {
    setState(() {
      for (final e in fields.entries) {
        if (e.key == 'ARTWORK_BASE64') {
          _setCover(e.value);
        } else if (_ctrl.containsKey(e.key)) {
          _ctrl[e.key]!.text = e.value;
        }
      }
      if (!_fileNameTouched && _origin == ForgeOrigin.grabber) _autoName(silent: true);
      _dirty = true;
      _statusMessage = "${fields.length} Field(s) Applied To Form. Review, Then SAVE.";
    });
  }

  void _autoName({bool silent = false}) {
    final name = SentinelPolicy.expectedFileName(
      {'TITLE': _v('TITLE'), 'ARTIST': _v('ARTIST'), 'ALBUM_ARTIST': _v('ALBUM_ARTIST'), 'TRACK': _v('TRACK')},
      displayName: _workingPath.split('/').last,
    );
    _fileNameCtrl.text = name;
    _fileNameTouched = !silent;
    if (!silent) setState(() => _dirty = true);
  }

  Future<void> _maybeFetchGhostProposals({required bool allowIndexing}) async {
    if (!mounted || _workingPath.isEmpty || _isProcessing) return;
    final mountGeneration = _mountGeneration;
    final ghostGeneration = ++_ghostGeneration;
    final workingPath = _workingPath;
    final path = _originalPath.isNotEmpty ? _originalPath : workingPath;
    final displayName = _originalDisplayName;
    final album = _v('ALBUM');
    if (!SentinelPolicy.isGhost(_v('TITLE'), _v('ARTIST'))) {
      if (_ghostProposals != null || _ghostProposalsLoading) {
        setState(() {
          _ghostProposals = null;
          _ghostProposalsLoading = false;
          _ghostProposalNote = "";
        });
      }
      return;
    }
    if (!allowIndexing && !(widget.ghostIndexWarm?.call() ?? SentinelGhostProposals.isIndexWarm)) {
      setState(() {
        _ghostProposals = const [];
        _ghostProposalsLoading = false;
        _ghostProposalNote = "GHOST GUESS: INDEX IS COLD — TAP RETRY GUESS TO LOAD AND SEARCH IT.";
      });
      return;
    }
    setState(() {
      _ghostProposals = null;
      _ghostProposalsLoading = true;
      _ghostProposalNote = allowIndexing
          ? "GHOST GUESS: SEARCHING THE LIBRARY — FIRST RUN INDEXES IT, THIS CAN TAKE A WHILE."
          : "GHOST GUESS: SEARCHING THE WARM LIBRARY INDEX.";
    });
    List<GhostProposal> found;
    try {
      final ForgeGhostProposalSearch search = widget.ghostProposalSearch ?? SentinelGhostProposals.proposeForFile;
      found = await search(
        path: path,
        displayName: displayName,
        album: album,
        allowIndexing: allowIndexing,
      );
    } catch (e) {
      if (!_isCurrentGhostTarget(mountGeneration, ghostGeneration, workingPath)) return;
      setState(() {
        _ghostProposalsLoading = false;
        _ghostProposals = const [];
        _ghostProposalNote = "GHOST GUESS: SEARCH FAULT — $e. TAP RETRY.";
      });
      return;
    }
    if (!_isCurrentGhostTarget(mountGeneration, ghostGeneration, workingPath)) return;
    setState(() {
      _ghostProposalsLoading = false;
      _ghostProposals = SentinelPolicy.isGhost(_v('TITLE'), _v('ARTIST')) ? found : null;
      _ghostProposalNote = _ghostProposals == null ? "" : found.isEmpty
          ? "GHOST GUESS: NO CLOSE MATCH IN THE LIBRARY — TRY SEARCH METADATA."
          : "GHOST GUESS: ${found.length} CANDIDATE${found.length == 1 ? '' : 'S'} FROM YOUR LIBRARY — A GUESS ONLY, NEVER SAVED ON ITS OWN.";
    });
  }

  Future<void> _applyGhostProposal(GhostProposal proposal) async {
    TapFeedback.machineTap();
    if (!mounted || _workingPath.isEmpty || _isProcessing || _ghostProposals?.contains(proposal) != true) return;
    final mountGeneration = _mountGeneration;
    final ghostGeneration = ++_ghostGeneration;
    final workingPath = _workingPath;
    final revisions = Map<String, int>.of(_fieldRevisions);
    Map<String, String> tags;
    try {
      tags = await _readTags(proposal.track.path);
    } catch (e) {
      if (!_isCurrentGhostTarget(mountGeneration, ghostGeneration, workingPath) || _ghostProposals?.contains(proposal) != true || _isProcessing) return;
      _setStatus("GHOST GUESS: COULDN'T READ THAT FILE'S TAGS: $e");
      return;
    }
    if (!_isCurrentGhostTarget(mountGeneration, ghostGeneration, workingPath) || _ghostProposals?.contains(proposal) != true || _isProcessing) return;
    if (tags.isEmpty) {
      _setStatus("GHOST GUESS: COULDN'T READ THAT FILE'S TAGS.");
      return;
    }
    final fields = <String, String>{};
    for (final key in const ['TITLE', 'ARTIST']) {
      final value = (tags[key] ?? '').trim();
      if (_fieldRevisions[key] == revisions[key] && value.isNotEmpty && SentinelPolicy.isUnusableName(_v(key))) fields[key] = value;
    }
    for (final key in const ['ALBUM', 'ALBUM_ARTIST', 'TRACK', 'GENRE', 'YEAR']) {
      final value = (tags[key] ?? '').trim();
      if (_fieldRevisions[key] == revisions[key] && value.isNotEmpty && _v(key).isEmpty) fields[key] = value;
    }
    if (fields.isEmpty) {
      _setStatus('GHOST GUESS: NOTHING TO FILL — THE FORM ALREADY HAS THOSE FIELDS.');
      return;
    }
    _applyToForm(fields);
    setState(() {
      _ghostProposals = _ghostProposals?.where((p) => p != proposal).toList();
      _statusMessage = 'GHOST GUESS APPLIED — REVIEW THE FIELDS, THEN SAVE & FIX ORIGINAL.';
    });
  }

  void _dismissGhostProposal(GhostProposal proposal) {
    TapFeedback.machineTap();
    if (!mounted || _ghostProposals?.contains(proposal) != true) return;
    _ghostGeneration++;
    setState(() {
      _ghostProposals = _ghostProposals?.where((p) => p != proposal).toList();
      if (_ghostProposals?.isEmpty == true) _ghostProposalNote = 'GHOST GUESS: DISMISSED — TRY SEARCH METADATA.';
    });
  }

  Widget _ghostProposalPanel(Color themeColor) {
    final proposals = _ghostProposals;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.black, border: Border.all(color: themeColor), borderRadius: BorderRadius.circular(6)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.psychology, color: Colors.purpleAccent, size: 18),
              const SizedBox(width: 8),
              const Expanded(child: Text('GHOST GUESS — FROM YOUR LIBRARY', style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 12, fontWeight: FontWeight.bold, color: Colors.purpleAccent))),
              if (_ghostProposalsLoading) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.purpleAccent)),
            ],
          ),
          const SizedBox(height: 8),
          Text(_ghostProposalNote, style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.white70, height: 1.4)),
          if (proposals != null && proposals.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final p in proposals)
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(color: Colors.black, border: Border.all(color: Colors.purpleAccent.withValues(alpha: 0.4)), borderRadius: BorderRadius.circular(4)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${p.confidencePct}% — ${p.track.artist} — ${p.track.title}', style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
                    if (p.track.album.isNotEmpty && p.track.album.toLowerCase() != 'unknown album')
                      Text(p.track.album, style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.white54)),
                    if (p.snippet.isNotEmpty)
                      Text(p.snippet.length > 90 ? '${p.snippet.substring(0, 90)}…' : p.snippet, style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.white38, height: 1.3)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _toolButton(key: const ValueKey('forge_ghost_use_this'), icon: Icons.check, label: 'USE THIS', color: Colors.purpleAccent, onPressed: _isProcessing ? null : () => _applyGhostProposal(p))),
                        const SizedBox(width: 8),
                        Expanded(child: _toolButton(key: const ValueKey('forge_ghost_dismiss'), icon: Icons.close, label: 'DISMISS', color: Colors.white54, onPressed: () => _dismissGhostProposal(p))),
                      ],
                    ),
                  ],
                ),
              ),
          ],
          if (!_ghostProposalsLoading && (proposals == null || proposals.isEmpty)) ...[
            const SizedBox(height: 8),
            _toolButton(key: const ValueKey('forge_ghost_retry'), icon: Icons.refresh, label: 'RETRY GUESS', color: Colors.purpleAccent, onPressed: _isProcessing ? null : () => _maybeFetchGhostProposals(allowIndexing: true)),
          ],
        ],
      ),
    );
  }

  Future<void> _searchMetadata() async {
    TapFeedback.machineTap();
    if (_workingPath.isEmpty) return;
    var artist = _v('ARTIST');
    var title = _v('TITLE');
    if (title.isEmpty) {
      final base = _originalDisplayName.contains('.') ? _originalDisplayName.substring(0, _originalDisplayName.lastIndexOf('.')) : _originalDisplayName;
      title = base;
    }
    setState(() {
      _isProcessing = true;
      _statusMessage = "Searching iTunes • Deezer • MusicBrainz • LRCLIB For \"${artist.isEmpty ? '' : '$artist - '}$title\"...";
    });
    try {
      final res = await MetadataSources.search(artist: artist, title: title, album: _v('ALBUM'), durationMs: _durationMs);
      if (!mounted) return;
      setState(() => _isProcessing = false);
      await _review(res.candidates, res, res.confidence);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _statusMessage = "ERR: Search Fault: $e";
      });
    }
  }

  Future<void> _acrIdentify() async {
    TapFeedback.machineTap();
    if (_workingPath.isEmpty) return;
    setState(() {
      _isProcessing = true;
      _statusMessage = "Fingerprinting 15s Of Audio Via ACRCloud...";
    });
    try {
      final hit = await MetadataSources.acrIdentify(_workingPath);
      if (!mounted) return;
      if (hit == null) {
        setState(() {
          _isProcessing = false;
          _statusMessage = "No Fingerprint Match. Try SEARCH METADATA With Artist + Title.";
        });
        return;
      }
      setState(() => _statusMessage = "Fingerprint: ${hit.artist} - ${hit.title}. Enriching Via Catalog Search...");
      SpiderResult? res;
      try {
        res = await MetadataSources.search(artist: hit.artist, title: hit.title, album: hit.album, durationMs: _durationMs > 0 ? _durationMs : hit.durationMs);
      } catch (_) {}
      if (!mounted) return;
      setState(() => _isProcessing = false);
      final candidates = [...(res?.candidates ?? const <MetaCandidate>[]), hit];
      final confidence = res != null && res.confidence > 0 ? res.confidence : hit.score.clamp(0.0, 1.0);
      await _review(candidates, res, confidence, heading: "ACR MATCH: ${hit.artist} - ${hit.title}");
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _statusMessage = "ERR: ACRCloud Fault: $e";
      });
    }
  }

  Future<void> _review(List<MetaCandidate> candidates, SpiderResult? res, double confidence, {String heading = 'REVIEW MATCH'}) async {
    if (candidates.isEmpty && (res == null || (res.lyricsPlain.isEmpty && res.lyricsSynced.isEmpty))) {
      _setStatus("No Match Found. Edit ARTIST / TITLE To Something Cleaner And Search Again.");
      return;
    }
    final picked = await showMetadataReview(
      context: context,
      current: _formMetadata(),
      candidates: candidates,
      themeColor: SovereignState.accentColor.value,
      lyricsPlain: res?.lyricsPlain ?? '',
      lyricsSynced: res?.lyricsSynced ?? '',
      confidence: confidence,
      heading: heading,
    );
    if (!mounted) return;
    if (picked == null || picked.isEmpty) {
      _setStatus("Review Closed. Form Unchanged.");
      return;
    }
    _applyToForm(picked);
  }

  Future<void> _findLyrics() async {
    TapFeedback.machineTap();
    if (_workingPath.isEmpty) return;
    if (_v('TITLE').isEmpty) {
      _setStatus("ERR: Lyrics Search Needs A TITLE.");
      return;
    }
    setState(() {
      _isProcessing = true;
      _statusMessage = "Searching LRCLIB For Lyrics...";
    });
    try {
      final r = await MetadataSources.fetchLyrics(artist: _v('ARTIST'), title: _v('TITLE'), album: _v('ALBUM'), durationMs: _durationMs);
      if (!mounted) return;
      setState(() => _isProcessing = false);
      if (r.plain.isEmpty && r.synced.isEmpty) {
        _setStatus("No Lyrics Found On LRCLIB For This Artist/Title/Duration.");
        return;
      }
      final picked = await showMetadataReview(
        context: context,
        current: _formMetadata(),
        candidates: const [],
        themeColor: SovereignState.accentColor.value,
        lyricsPlain: r.plain,
        lyricsSynced: r.synced,
        heading: 'LYRICS FOUND',
      );
      if (!mounted || picked == null || picked.isEmpty) return;
      _applyToForm(picked);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _statusMessage = "ERR: Lyrics Fault: $e";
      });
    }
  }

  Future<void> _launchKaraokeSync() async {
    TapFeedback.machineTap();
    final raw = _ctrl['LYRICS']!.text;
    if (raw.trim().isEmpty || _workingPath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('MOUNT A FILE AND LOAD LYRICS FIRST.', style: TextStyle(fontFamily: 'ShareTechMono'))));
      return;
    }
    final plain = Lrc.isSynced(raw) ? Lrc.stripTimestamps(raw) : raw;
    final lrc = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => LyricSyncScreen(filePath: _workingPath, title: _v('TITLE'), artist: _v('ARTIST'), rawLyrics: plain),
      ),
    );
    if (!mounted || lrc == null || lrc.isEmpty) return;
    setState(() {
      _ctrl['LYRICS']!.text = lrc;
      _dirty = true;
      _statusMessage = "Synced Lyrics Loaded Into Form. SAVE To Embed Them (Player Karaoke Reads Them).";
    });
  }

  Future<void> _playInPlayer() async {
    TapFeedback.machineTap();
    if (_workingPath.isEmpty) return;
    await AudioService.playNow(File(_workingPath));
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const TheaterScreen()));
  }

  Future<String> _stageForExport(String name) async {
    final temp = await StorageClient.tempDir();
    final dir = Directory('$temp/export_${DateTime.now().microsecondsSinceEpoch}');
    dir.createSync(recursive: true);
    final target = '${dir.path}/$name';
    try {
      await File(_workingPath).copy(target);
    } catch (e) {
      try {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      } catch (_) {}
      rethrow;
    }
    return target;
  }

  Future<void> _save({bool asCopy = false}) async {
    TapFeedback.machineTap();
    if (_workingPath.isEmpty || _isProcessing) return;
    final ext = TitleCleaner.extensionOf(_workingPath);
    if (!TagIO.canWrite(_workingPath)) {
      _setStatus("ERR: .${ext.toUpperCase()} Files Can't Hold Tags Here.\nRe-Grab As M4A, Or Convert In WORKBENCH First.");
      return;
    }
    final meta = _formMetadata();
    final title = _v('TITLE');
    final desiredName = TitleCleaner.withExtension(
      _fileNameCtrl.text.trim().isEmpty ? SentinelPolicy.expectedFileName(meta, displayName: _workingPath.split('/').last) : _fileNameCtrl.text.trim(),
      ext,
    );

    setState(() {
      _isProcessing = true;
      _statusMessage = "Writing Tags To Working Copy...";
    });

    try {
      final staged = ForgeStagedEdits.buildActions(original: _loadedTags, form: meta);
      if (staged.isNotEmpty) {
        final diff = ForgeStagedEdits.diffPreview(original: _loadedTags, actions: staged);
        final preview = await _confirm(
          'SAVE THESE CHANGES?',
          '${ForgeStagedEdits.renderDiff(diff)}\n\nOne write to the working copy, then the save continues.',
          'WRITE TAGS',
        );
        if (!mounted) return;
        if (!preview) {
          setState(() {
            _isProcessing = false;
            _statusMessage = 'Save Canceled At Diff Preview. Nothing Written.';
          });
          return;
        }
      }
      final edit = await ForgeEditExecutor.applyToFile(_workingPath, staged, read: _readTags);
      if (!mounted) return;
      final refusedNote = edit.refused.isEmpty
          ? ''
          : '\nWARN: Skipped ${edit.refused.map((c) => c.reason).join('; ')}.';
      if (edit.outcome == ForgeEditOutcome.appliedWithMismatch) {
        final go = await _confirm("READ-BACK MISMATCH", "After writing, these fields did not read back as entered: ${edit.mismatches.join(', ')}.\n\nSave anyway?", "SAVE ANYWAY");
        if (!mounted) return;
        if (!go) {
          setState(() {
            _isProcessing = false;
            _statusMessage = "Save Aborted. Read-Back Mismatch On ${edit.mismatches.join('/')}.";
          });
          return;
        }
      } else if (!edit.ok) {
        setState(() {
          _isProcessing = false;
          _statusMessage = "ERR: Tag Write Failed (${edit.detail}). Nothing Was Saved.";
        });
        return;
      }

      final previousWorking = _workingPath;
      final previousOriginal = _originalPath;
      SaveResult result;
      var fixOriginal = _originUri != null && !asCopy;
      if (fixOriginal) {
        setState(() => _statusMessage = "Requesting Permission To Modify The Original...");
        final granted = await StorageClient.requestWriteAccess([_originUri!]);
        if (!mounted) return;
        if (!granted) {
          final fallback = await _confirm("PERMISSION DENIED", "Android did not allow changing the original file.\n\nSave the fixed song as a new copy in Music instead?", "SAVE COPY");
          if (!mounted) return;
          if (!fallback) {
            setState(() {
              _isProcessing = false;
              _statusMessage = "Save Canceled. Tags Are Still In The Working Copy — Nothing Lost.";
            });
            return;
          }
          fixOriginal = false;
        }
      }

      if (fixOriginal) {
        setState(() => _statusMessage = "Writing Fixed File Over The Original...");
        result = await StorageClient.overwriteOriginal(
          uri: _originUri!,
          workingPath: _workingPath,
          displayName: desiredName == _originalDisplayName ? null : desiredName,
        );
      } else {
        setState(() => _statusMessage = "Adding Fixed File To Music...");
        final exportPath = await _stageForExport(desiredName);
        try {
          result = await StorageClient.exportToLibrary(exportPath, title.isEmpty ? desiredName : title);
        } finally {
          try {
            File(exportPath).parent.deleteSync(recursive: true);
          } catch (_) {}
        }
      }

      var finalNote = "";
      if (result.path.isNotEmpty && File(result.path).existsSync()) {
        final finalBack = await _readTags(result.path);
        final finalMismatch = TagIO.verify(meta, finalBack);
        finalNote = finalMismatch.isEmpty ? "Round-Trip Verified On Final File." : "WARN: Final File Read-Back Differs On ${finalMismatch.join('/')}.";
      } else {
        finalNote = "WARN: Saved File Could Not Be Re-Read, So The Write-Back Is Unverified.";
      }

      if (!mounted) return;

      if (result.path.isNotEmpty) {
        await AudioService.replacePathInQueue(previousWorking, result.path);
        if (previousOriginal.isNotEmpty && previousOriginal != result.path) {
          await AudioService.replacePathInQueue(previousOriginal, result.path);
        }
        await AudioService.refreshNowPlaying();
      }

      String newWorking = "";
      var owns = false;
      if (result.path.isNotEmpty && File(result.path).existsSync()) {
        try {
          newWorking = await StorageClient.copyToStaging(result.path);
          owns = true;
        } catch (_) {}
      }

      if (_ownsWorkingCopy && previousWorking.isNotEmpty && previousWorking != newWorking) {
        try {
          File(previousWorking).deleteSync();
        } catch (_) {}
      }

      final back = newWorking.isEmpty ? <String, String>{} : await _readTags(newWorking);
      if (!mounted) return;
      TapFeedback.machineConfirm();
      final where = result.displayName.isNotEmpty ? result.displayName : desiredName;
      final renameNote = result.renamed ? '' : '\nWARN: Rename Did Not Take — The File Is Still Named "$where".';
      setState(() {
        _workingPath = newWorking;
        _ownsWorkingCopy = owns;
        _originUri = result.uri.isNotEmpty ? result.uri : _originUri;
        _originalPath = result.path;
        _originalDisplayName = where;
        _origin = ForgeOrigin.library;
        _loadedTags = back.isEmpty ? meta : back;
        _fileNameCtrl.text = where;
        _fileNameTouched = false;
        _dirty = false;
        _isProcessing = false;
        _statusMessage = "${fixOriginal ? 'ORIGINAL FIXED' : 'SAVED TO MUSIC'} ✓ $where\n$finalNote$refusedNote$renameNote${newWorking.isEmpty ? '\nFile Released From Forge.' : ''}";
      });
      StorageClient.bumpLibrary();
      GhostCommandBus.clearForgeFollowUp();
      if (where != SentinelPolicy.expectedFileName(meta, displayName: where)) {
        if (result.path.isNotEmpty) {
          GhostCommandBus.offerForgeFollowUp(
            request: ForgeRequest(
              path: result.path,
              origin: ForgeOrigin.library,
              originUri: result.uri.isEmpty ? null : result.uri,
              suggestedFileName: SentinelPolicy.expectedFileName(meta, displayName: where),
            ),
            displayName: where,
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _statusMessage = "ERR: Save Fault: $e\nTags Remain In The Working Copy — Nothing Lost.";
      });
    }
  }

  Widget _buildField(String key, String label, Color themeColor, {bool multiLine = false, TextInputType? keyboard}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextField(
        key: ValueKey('forge_field_$key'),
        controller: _ctrl[key],
        maxLines: multiLine ? 6 : 1,
        minLines: 1,
        keyboardType: keyboard,
        style: TextStyle(fontFamily: 'ShareTechMono', color: themeColor, fontSize: multiLine ? 13 : 15),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54),
          enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: themeColor.withValues(alpha: 0.3))),
          focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: themeColor)),
          filled: true,
          fillColor: Colors.black,
          isDense: true,
        ),
        enabled: !_isProcessing,
      ),
    );
  }

  Widget _toolButton({required IconData icon, required String label, required Color color, required VoidCallback? onPressed, Key? key}) {
    return OutlinedButton.icon(
      key: key,
      onPressed: onPressed,
      icon: Icon(icon, color: color, size: 18),
      label: Text(label, style: TextStyle(fontFamily: 'ShareTechMono', color: color, fontWeight: FontWeight.bold, fontSize: 12)),
      style: OutlinedButton.styleFrom(side: BorderSide(color: color.withValues(alpha: 0.5)), backgroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8)),
    );
  }

  void _showForgeManual() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Material(
        color: Colors.black,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16)), side: BorderSide(color: Colors.cyanAccent)),
        child: SafeArea(
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.75,
            maxChildSize: 0.95,
            builder: (ctx, scroll) => SingleChildScrollView(
              controller: scroll,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.help_outline, color: Colors.cyanAccent),
                      const SizedBox(width: 8),
                      const Expanded(child: Text('FORGE FIELD MANUAL', style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.cyanAccent))),
                      IconButton(icon: const Icon(Icons.close, color: Colors.white54), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  _mh('MOUNT'),
                  _mb('MOUNT AUDIO FILE or EDIT IN FORGE from Library/Player. A private working copy opens in the Grid.Nothing writes to the original until SAVE.'),
                  _mh('FIELDS'),
                  _mb('Fill TITLE, ARTIST, ALBUM, GENRE, TRACK, DISC, YEAR, COMMENT. SEARCH METADATA shows iTunes, Deezer, and MusicBrainz candidates. IDENTIFY uses ACRCloud. APPLY only after you review the sheet.'),
                  _mh('GHOST GUESS'),
                   _mb('A file with no usable TITLE or ARTIST gets a GHOST GUESS from an already warm library index: up to 3 candidates, matched by meaning, each with a confidence. Mounting never loads a cold index; RETRY GUESS can load and search it. USE THIS fills missing fields from that file\'s tags without replacing your edits — nothing is saved until you tap SAVE. DISMISS drops a candidate.'),
                  _mh('ART'),
                  _mb('BROWSE ART picks a JPEG/PNG, CLEAR ART removes embedded cover. FIND pulls lyrics from LRCLIB when logged in.'),
                  _mh('SAVE'),
                  _mb('SAVE AS NEW COPY writes a fixed file into Music. SAVE & FIX ORIGINAL rewrites the original only after Android grants access. Set USE COPIES when mounting from Files if this is unwanted.'),
                  _mh('PROTECTION'),
                  _mb('Undo with STRIP to Core or CLEAR ALL before saving. FIND and SYNC never save. All field edits sit in the form until you press SAVE.'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _mh(String t) => Padding(padding: const EdgeInsets.only(top: 14, bottom: 4), child: Text(t, style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 12, fontWeight: FontWeight.bold, color: Colors.amberAccent)));

  Widget _mb(String t) => Text(t, style: const TextStyle(fontFamily: 'VT323', fontSize: 15, color: Colors.white70, height: 1.35));

  void _openMediaInspector() {
    TapFeedback.machineTap();
    final target = _originalPath.isNotEmpty ? _originalPath : (_workingPath.isNotEmpty ? _workingPath : null);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MediaInspectorScreen(
          initialPath: target,
          titleHint: _v('TITLE').isNotEmpty ? _v('TITLE') : (_originalDisplayName.isNotEmpty ? _originalDisplayName : null),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Color>(
      valueListenable: SovereignState.accentColor,
      builder: (context, themeColor, child) {
        final mountedFile = _workingPath.isNotEmpty;
        final isErr = _statusMessage.startsWith("ERR");
        final canFix = _originUri != null;
        return Container(
          color: Colors.transparent,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text("THE FORGE", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 22, fontWeight: FontWeight.bold, color: themeColor, letterSpacing: 1.2))),
                    IconButton(
                      icon: const Icon(Icons.analytics_outlined, color: Colors.cyanAccent),
                      tooltip: "MEDIAINFO & FORENSICS",
                      onPressed: _isProcessing ? null : _openMediaInspector,
                    ),
                    if (_dirty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(border: Border.all(color: Colors.amberAccent), borderRadius: BorderRadius.circular(4)),
                        child: const Text("UNSAVED", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 11, color: Colors.amberAccent)),
                      ),
                    IconButton(
                      icon: Icon(Icons.help_outline, color: themeColor),
                      tooltip: "FIELD MANUAL",
                      onPressed: _showForgeManual,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_isProcessing) LinearProgressIndicator(minHeight: 2, backgroundColor: Colors.white12, valueColor: AlwaysStoppedAnimation<Color>(themeColor)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(color: Colors.black, border: Border.all(color: isErr ? Colors.redAccent : themeColor)),
                  child: Text("> $_statusMessage", textAlign: TextAlign.center, style: TextStyle(fontFamily: 'VT323', fontSize: 14, color: isErr ? Colors.redAccent : themeColor, height: 1.2)),
                ),
                Row(
                  children: [
                    Expanded(
                      child: CyberTapFeedback(
                        child: OutlinedButton.icon(
                          onPressed: _isProcessing ? null : _pickFile,
                          icon: Icon(Icons.folder_open, color: themeColor),
                          label: Text("MOUNT AUDIO FILE", style: TextStyle(fontFamily: 'ShareTechMono', color: themeColor, fontWeight: FontWeight.bold)),
                          style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), side: BorderSide(color: themeColor), backgroundColor: Colors.black),
                        ),
                      ),
                    ),
                    if (mountedFile) ...[
                      const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(color: Colors.black, border: Border.all(color: Colors.white54), borderRadius: BorderRadius.circular(4)),
                        child: IconButton(onPressed: _isProcessing ? null : _eject, icon: const Icon(Icons.eject, color: Colors.white54), tooltip: "EJECT (ORIGINAL UNTOUCHED)"),
                      ),
                    ],
                  ],
                ),
                if (mountedFile) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _fileNameCtrl,
                    enabled: !_isProcessing,
                    onChanged: (_) {
                      _fileNameTouched = true;
                      if (!_dirty) setState(() => _dirty = true);
                    },
                    style: const TextStyle(fontFamily: 'ShareTechMono', color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      labelText: "FILE NAME ON SAVE",
                      labelStyle: const TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54),
                      enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: themeColor.withValues(alpha: 0.3))),
                      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: themeColor)),
                      filled: true,
                      fillColor: Colors.black.withValues(alpha: 0.80),
                      isDense: true,
                      suffixIcon: IconButton(
                        tooltip: "AUTO NAME FROM TAGS",
                        icon: Icon(Icons.auto_fix_high, color: themeColor),
                        onPressed: _isProcessing ? null : () => _autoName(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _toolButton(icon: Icons.play_circle_fill, label: "PLAY IN PLAYER", color: Colors.greenAccent, onPressed: _isProcessing ? null : _playInPlayer)),
                      const SizedBox(width: 8),
                      Expanded(child: _toolButton(icon: Icons.analytics_outlined, label: "MEDIAINFO", color: Colors.cyanAccent, onPressed: _isProcessing ? null : _openMediaInspector)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _toolButton(icon: Icons.hearing, label: "IDENTIFY [ACR]", color: Colors.blueAccent, onPressed: _isProcessing ? null : _acrIdentify)),
                      const SizedBox(width: 8),
                      Expanded(child: _toolButton(icon: Icons.travel_explore, label: "SEARCH METADATA", color: Colors.purpleAccent, onPressed: _isProcessing ? null : _searchMetadata)),
                    ],
                  ),
                  if (_ghostProposalsLoading || _ghostProposals != null) ...[
                    const SizedBox(height: 12),
                    _ghostProposalPanel(themeColor),
                  ],
                  const SizedBox(height: 20),
                  Center(
                    child: GestureDetector(
                      onTap: _isProcessing ? null : _pickCoverArt,
                      child: Container(
                        height: 160,
                        width: 160,
                        decoration: BoxDecoration(color: Colors.black, border: Border.all(color: themeColor.withValues(alpha: 0.5))),
                        child: _coverBytes != null
                            ? Image.memory(_coverBytes!, fit: BoxFit.cover, gaplessPlayback: true)
                            : Icon(Icons.add_photo_alternate, size: 64, color: themeColor.withValues(alpha: 0.3)),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton.icon(onPressed: _isProcessing ? null : _pickCoverArt, icon: Icon(Icons.image_search, size: 16, color: themeColor), label: Text("BROWSE ART", style: TextStyle(fontFamily: 'ShareTechMono', color: themeColor))),
                      TextButton.icon(onPressed: _isProcessing || _coverBytes == null ? null : _clearCoverArt, icon: const Icon(Icons.delete_outline, size: 16, color: Colors.redAccent), label: const Text("CLEAR ART", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.redAccent))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildField('TITLE', 'TITLE', themeColor),
                  _buildField('ARTIST', 'ARTIST', themeColor),
                  _buildField('ALBUM', 'ALBUM', themeColor),
                  _buildField('ALBUM_ARTIST', 'ALBUM ARTIST', themeColor),
                  Row(children: [
                    Expanded(child: _buildField('YEAR', 'YEAR', themeColor, keyboard: TextInputType.number)),
                    const SizedBox(width: 12),
                    Expanded(flex: 2, child: _buildField('GENRE', 'GENRE', themeColor)),
                  ]),
                  Row(children: [
                    Expanded(child: _buildField('TRACK', 'TRACK', themeColor, keyboard: TextInputType.number)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildField('TRACK_TOTAL', 'OF', themeColor, keyboard: TextInputType.number)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildField('DISC_NO', 'DISC', themeColor, keyboard: TextInputType.number)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildField('DISC_TOTAL', 'OF', themeColor, keyboard: TextInputType.number)),
                  ]),
                  _buildField('COMPOSER', 'COMPOSER', themeColor),
                  _buildField('PRODUCER', 'PRODUCER', themeColor),
                  Row(
                    children: [
                      Text("LYRICS", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 12, color: themeColor)),
                      const SizedBox(width: 8),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _ctrl['LYRICS']!,
                        builder: (context, value, _) {
                          if (value.text.trim().isEmpty) return const SizedBox.shrink();
                          final synced = Lrc.isSynced(value.text);
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(border: Border.all(color: synced ? Colors.cyanAccent : Colors.white24), borderRadius: BorderRadius.circular(3)),
                            child: Text(synced ? "SYNCED" : "PLAIN", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 9, color: synced ? Colors.cyanAccent : Colors.white54)),
                          );
                        },
                      ),
                      const Spacer(),
                      TextButton.icon(onPressed: _isProcessing ? null : _findLyrics, icon: const Icon(Icons.lyrics, size: 16, color: Colors.cyanAccent), label: const Text("FIND", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.cyanAccent, fontSize: 12))),
                      TextButton.icon(onPressed: _isProcessing ? null : _launchKaraokeSync, icon: const Icon(Icons.mic_external_on, size: 16, color: Colors.amberAccent), label: const Text("SYNC", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.amberAccent, fontSize: 12))),
                    ],
                  ),
                  _buildField('LYRICS', 'LYRICS (PLAIN OR [MM:SS.xx] LRC)', themeColor, multiLine: true),
                  _buildField('COMMENT', 'COMMENT', themeColor),
                  Row(children: [
                    Expanded(child: _buildField('LANGUAGE', 'LANGUAGE', themeColor)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildField('ENCODER', 'ENCODER', themeColor)),
                  ]),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(child: _toolButton(icon: Icons.undo, label: "RESET", color: Colors.white70, onPressed: _isProcessing || !_dirty ? null : _resetForm)),
                      const SizedBox(width: 8),
                      Expanded(child: _toolButton(icon: Icons.cleaning_services, label: "STRIP", color: Colors.amberAccent, onPressed: _isProcessing ? null : _stripToCore)),
                      const SizedBox(width: 8),
                      Expanded(child: _toolButton(icon: Icons.delete_sweep, label: "CLEAR", color: Colors.redAccent, onPressed: _isProcessing ? null : _clearForm)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  CyberTapFeedback(
                    child: ElevatedButton.icon(
                      onPressed: _isProcessing ? null : () => _save(),
                      icon: Icon(canFix ? Icons.build_circle : Icons.save_alt, color: Colors.black),
                      label: Text(canFix ? "SAVE & FIX ORIGINAL" : "SAVE TO MUSIC", style: const TextStyle(fontFamily: 'ShareTechMono', color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 18), backgroundColor: themeColor, disabledBackgroundColor: themeColor.withValues(alpha: 0.2)),
                    ),
                  ),
                  if (canFix) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _isProcessing ? null : () => _save(asCopy: true),
                      child: const Text("SAVE AS A NEW COPY INSTEAD", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white54, fontSize: 12)),
                    ),
                  ],
                  const SizedBox(height: 32),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
