// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'forge_request.dart';

class GhostForgeFollowUp {
  final int id;
  final ForgeRequest request;
  final String displayName;
  final DateTime createdAt;

  const GhostForgeFollowUp({required this.id, required this.request, required this.displayName, required this.createdAt});

  bool get isCurrent {
    final age = DateTime.now().difference(createdAt);
    return id == GhostCommandBus.forgeFollowUpGeneration &&
        age >= Duration.zero && age < const Duration(minutes: 10);
  }
}

enum GrabberMediaMode { m4a, mp3, original, video }

class GrabberSearchHit {
  final String title;
  final String artistOrChannel;
  final String url;
  final int durationSeconds;
  final String source;

  const GrabberSearchHit({
    required this.title,
    required this.artistOrChannel,
    required this.url,
    this.durationSeconds = 0,
    this.source = 'youtube',
  });
}

class GrabberCommand {
  final String queryOrUrl;
  final bool isSearchQuery;
  final String source;
  final GrabberMediaMode mode;
  final bool autoDownloadTopResult;
  final bool sendToForgeWhenDone;
  final Completer<String>? onResult;

  const GrabberCommand({
    required this.queryOrUrl,
    this.isSearchQuery = true,
    this.source = 'youtube',
    this.mode = GrabberMediaMode.m4a,
    this.autoDownloadTopResult = false,
    this.sendToForgeWhenDone = false,
    this.onResult,
  });
}

enum WorkbenchTaskType {
  transcribeLyricsWhisper,
  analyzeReplayGain,
  openEq,
}

class WorkbenchCommand {
  final String? filePath;
  final WorkbenchTaskType task;
  final Completer<String>? onResult;

  const WorkbenchCommand({
    this.filePath,
    required this.task,
    this.onResult,
  });
}



class GhostCommandBus {
  static final ValueNotifier<GrabberCommand?> pendingGrabberCommand =
      ValueNotifier<GrabberCommand?>(null);

  static final ValueNotifier<WorkbenchCommand?> pendingWorkbenchCommand =
      ValueNotifier<WorkbenchCommand?>(null);

  static String? lastMountedForgePath;
  static String? lastGrabbedUrl;
  static GhostForgeFollowUp? pendingForgeFollowUp;
  static int forgeFollowUpGeneration = 0;
  static final ValueNotifier<int> proactiveChanges = ValueNotifier<int>(0);

  static void clearForgeFollowUp() {
    pendingForgeFollowUp = null;
    forgeFollowUpGeneration++;
    proactiveChanges.value++;
  }

  static void offerForgeFollowUp({required ForgeRequest request, required String displayName}) {
    pendingForgeFollowUp = GhostForgeFollowUp(
      id: ++forgeFollowUpGeneration,
      request: request,
      displayName: displayName,
      createdAt: DateTime.now(),
    );
    proactiveChanges.value++;
  }
}
