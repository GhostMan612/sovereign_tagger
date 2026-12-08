// Copyright (c) 2024 Jhin Lee — MIT License (see ../LICENSE).
//
// Vendored excerpt from leehack/llamadart v0.26.0 (main 5257438473b97c297dcb7010028a162a0422bed6).
// Sources: lib/src/backends/llama_cpp/gpu_memory_fit.dart and
// lib/src/core/models/config/gpu_device_info.dart.
// Copied verbatim: GpuMemoryFitStatus + constants (gpu_memory_fit.dart
// lines 7-27), GpuMemoryFitNativeResult (lines 75-110),
// GpuMemoryFitOutcome / GpuMemoryFitDevice / GpuMemoryFitReport
// (gpu_device_info.dart lines 74-183), gpuMemoryFitSkipReason /
// gpuMemoryFitOutcome / gpuMemoryFitLogMessage (gpu_memory_fit.dart
// lines 116-174).
// NOT copied: GpuMemoryFitRequest and the GpuMemoryFitRunner typedef
// (gpu_memory_fit.dart lines 32-73, 112-114) and the native runner in
// lib/src/backends/llama_cpp/native_gpu_memory_fit.dart — all of them take
// dart:ffi pointers into llamadart's generated bindings and a loaded
// llamadart-native runtime. The native fit call is ideas-only until a
// backend lands; this file is the pure-Dart decision surface for it
// (skip reason, outcome classification, log message).

enum GpuMemoryFitStatus {
  /// The load is projected to fit, with parameters possibly unchanged.
  success,

  /// No fitting allocation exists, or the parameters cannot be adjusted.
  failure,

  /// A hard error, such as an unreadable model.
  error,

  /// The native call caught an exception.
  exception,
}

/// The default `llama_model_params.n_gpu_layers` the fit requires as input and
/// leaves unchanged when everything fits.
const int gpuMemoryFitDefaultLayers = -1;

/// `n_ctx_min` that keeps the context as requested.
const int gpuMemoryFitKeepContext = 0xFFFFFFFF;



/// How a [ModelParams.gpuMemoryFit] request changed a load.
enum GpuMemoryFitOutcome {
  /// Everything fits: the load keeps its requested layers and context.
  unchanged,

  /// Fewer layers, or a smaller context, than requested.
  reduced,

  /// No layer fits, so the model loads on the CPU.
  cpu,

  /// The load was not fitted; [GpuMemoryFitReport.reason] says why.
  skipped,
}

/// One GPU's memory in a [GpuMemoryFitReport].
class GpuMemoryFitDevice {
  /// The ggml device name, such as `Vulkan0`.
  final String name;

  /// Free device memory in bytes when the fit measured it.
  final int freeBytes;

  /// Total device memory in bytes.
  final int totalBytes;

  /// Bytes the fitted load puts on the device for model weights.
  final int modelBytes;

  /// Bytes the fitted load puts on the device for the context (KV cache).
  final int contextBytes;

  /// Bytes the fitted load puts on the device for compute buffers.
  final int computeBytes;

  /// Creates a [GpuMemoryFitDevice].
  const GpuMemoryFitDevice({
    required this.name,
    required this.freeBytes,
    required this.totalBytes,
    required this.modelBytes,
    required this.contextBytes,
    required this.computeBytes,
  });

  /// Bytes the fitted load is projected to use on the device.
  int get projectedBytes => modelBytes + contextBytes + computeBytes;

  @override
  String toString() =>
      'GpuMemoryFitDevice(name: $name, free: $freeBytes, total: $totalBytes, '
      'projected: $projectedBytes)';
}

/// What a [ModelParams.gpuMemoryFit] request did to a load.
class GpuMemoryFitReport {
  /// How the fit changed the load.
  final GpuMemoryFitOutcome outcome;

  /// Why the load was not fitted, for [GpuMemoryFitOutcome.skipped].
  final String? reason;

  /// Offloadable layers of the model, the output layer included.
  final int modelLayers;

  /// GPU layers the load uses.
  final int gpuLayers;

  /// Context size the load uses; `0` when the fit did not choose one.
  final int contextSize;

  /// The free memory left on each GPU that the fit was asked for.
  final int marginBytes;

  /// The GPUs of the load, empty when the load was not fitted.
  final List<GpuMemoryFitDevice> devices;

  /// How long the fit took.
  final Duration elapsed;

  /// Creates a [GpuMemoryFitReport].
  const GpuMemoryFitReport({
    required this.outcome,
    this.reason,
    this.modelLayers = 0,
    this.gpuLayers = 0,
    this.contextSize = 0,
    this.marginBytes = 0,
    this.devices = const [],
    this.elapsed = Duration.zero,
  });

  @override
  String toString() {
    final buffer = StringBuffer(
      'GpuMemoryFitReport(${outcome.name}, gpuLayers: $gpuLayers of '
      '$modelLayers, contextSize: $contextSize, marginBytes: $marginBytes',
    );
    for (final device in devices) {
      buffer.write(
        ', ${device.name}: free ${device.freeBytes}, projected '
        '${device.projectedBytes}',
      );
    }
    if (reason != null) buffer.write(', reason: $reason');
    buffer.write(')');
    return buffer.toString();
  }
}

final class GpuMemoryFitNativeResult {
  /// Creates a result.
  const GpuMemoryFitNativeResult({
    required this.status,
    this.error,
    this.offloadableLayers = 0,
    this.skippedLayers = 0,
    this.trainedContextSize = 0,
    this.devices = const [],
  });

  /// How the fit ended.
  final GpuMemoryFitStatus status;

  /// The native error message of a status other than success.
  final String? error;

  /// Offloadable layers of the model, the output layer and the skipped layers
  /// excluded.
  final int offloadableLayers;

  /// Layers llama.cpp counts for offload but never runs in the main graph,
  /// such as NextN/MTP layers.
  final int skippedLayers;

  /// The `n_gpu_layers` that offloads everything: every layer, the skipped
  /// ones and the output layer.
  int get modelLayers => offloadableLayers + skippedLayers + 1;

  /// The context size the model was trained with.
  final int trainedContextSize;

  /// The GPUs of the load, projected with the fitted parameters.
  final List<GpuMemoryFitDevice> devices;
}


String? gpuMemoryFitSkipReason({
  required String operatingSystem,
  required int gpuLayers,
  required bool noGpuDevice,
}) {
  if (operatingSystem != 'linux' && operatingSystem != 'windows') {
    return 'GPU memory fit applies to Linux and Windows loads; $operatingSystem '
        'shares memory between the CPU and the GPU.';
  }
  if (gpuLayers == 0) {
    return 'The load offloads no layer to a GPU.';
  }
  if (noGpuDevice) {
    return 'The load selects no GPU device.';
  }
  return null;
}

/// How a successful fit changed a load.
///
/// [fittedLayers] is the `n_gpu_layers` the fit left; [offloadableLayers]
/// counts the output layer.
GpuMemoryFitOutcome gpuMemoryFitOutcome({
  required int fittedLayers,
  required int offloadableLayers,
  required bool contextReduced,
}) {
  if (fittedLayers == 0) return GpuMemoryFitOutcome.cpu;
  final allLayers =
      fittedLayers == gpuMemoryFitDefaultLayers ||
      fittedLayers >= offloadableLayers;
  return allLayers && !contextReduced
      ? GpuMemoryFitOutcome.unchanged
      : GpuMemoryFitOutcome.reduced;
}

/// The message logged for [report] of a fit that ran.
String gpuMemoryFitLogMessage(GpuMemoryFitReport report) {
  final devices = [
    for (final device in report.devices)
      '${device.name}: ${device.freeBytes} bytes free, '
          '${device.projectedBytes} projected',
  ].join('; ');
  final suffix = devices.isEmpty ? '' : ' ($devices)';
  return switch (report.outcome) {
    GpuMemoryFitOutcome.unchanged =>
      'gpuMemoryFit: all ${report.modelLayers} layers fit with a '
          '${report.marginBytes}-byte margin$suffix.',
    GpuMemoryFitOutcome.reduced =>
      'gpuMemoryFit: offloading ${report.gpuLayers} of ${report.modelLayers} '
          'layers, context ${report.contextSize}, to fit free GPU memory '
          'with a ${report.marginBytes}-byte margin$suffix.',
    GpuMemoryFitOutcome.cpu =>
      'gpuMemoryFit: no layer fits free GPU memory with a '
          '${report.marginBytes}-byte margin, so the model loads on the '
          'CPU$suffix.',
    GpuMemoryFitOutcome.skipped => 'gpuMemoryFit skipped: ${report.reason}',
  };
}
