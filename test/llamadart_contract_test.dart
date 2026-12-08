// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
//
// Contract tests for the vendored llamadart slice
// (third_party/llamadart, MIT, leehack/llamadart v0.26.0, main
// 5257438473b97c297dcb7010028a162a0422bed6).
// Pure Dart only: no device, no native library, no model file.

import 'package:flutter_test/flutter_test.dart';
import 'package:llamadart/gpu_memory_fit.dart';
import 'package:llamadart/llama_exceptions.dart';
import 'package:llamadart/model_fd_api.dart';

void main() {
  group('ModelFdStatus', () {
    test('round-trips every documented code 0-6', () {
      expect(ModelFdStatus.success.value, 0);
      expect(ModelFdStatus.invalidArgument.value, 1);
      expect(ModelFdStatus.unsupported.value, 2);
      expect(ModelFdStatus.invalidDescriptor.value, 3);
      expect(ModelFdStatus.sizeMismatch.value, 4);
      expect(ModelFdStatus.loadFailed.value, 5);
      expect(ModelFdStatus.error.value, 6);
      for (var i = 0; i <= 6; i++) {
        expect(ModelFdStatus.fromValue(i)?.value, i);
      }
    });

    test('unknown codes return null', () {
      expect(ModelFdStatus.fromValue(-1), isNull);
      expect(ModelFdStatus.fromValue(7), isNull);
      expect(ModelFdStatus.fromValue(99), isNull);
    });
  });

  group('modelFdFailure', () {
    test('success status has no failure', () {
      expect(
        () => modelFdFailure(ModelFdStatus.success.value, size: 1024),
        throwsStateError,
      );
    });

    test('invalidArgument maps to LlamaArgumentException', () {
      final e = modelFdFailure(ModelFdStatus.invalidArgument.value, size: 0);
      expect(e, isA<LlamaArgumentException>());
    });

    test('unsupported maps to LlamaUnsupportedException naming Windows', () {
      final e = modelFdFailure(ModelFdStatus.unsupported.value, size: 0);
      expect(e, isA<LlamaUnsupportedException>());
      expect(e.message, contains('Windows'));
    });

    test('invalidDescriptor names the fileDescriptor argument', () {
      final e = modelFdFailure(ModelFdStatus.invalidDescriptor.value, size: 0);
      expect(e, isA<LlamaArgumentException>());
      expect((e as LlamaArgumentException).name, 'fileDescriptor');
    });

    test('sizeMismatch carries the expected size', () {
      final e = modelFdFailure(ModelFdStatus.sizeMismatch.value, size: 4096);
      expect(e, isA<LlamaArgumentException>());
      expect((e as LlamaArgumentException).name, 'size');
      expect((e as LlamaArgumentException).invalidValue, 4096);
      expect(e.message, contains('4096'));
    });

    test('loadFailed and error map to LlamaModelException', () {
      expect(
        modelFdFailure(ModelFdStatus.loadFailed.value, size: 1),
        isA<LlamaModelException>(),
      );
      expect(
        modelFdFailure(ModelFdStatus.error.value, size: 1),
        isA<LlamaModelException>(),
      );
    });

    test('unknown status maps to LlamaModelException naming the code', () {
      final e = modelFdFailure(42, size: 1);
      expect(e, isA<LlamaModelException>());
      expect(e.message, contains('42'));
    });
  });

  group('modelFdUnsupported', () {
    test('Windows wording names the missing descriptor loader', () {
      final e = modelFdUnsupported(isWindows: true);
      expect(e, isA<LlamaUnsupportedException>());
      expect(e.message, contains('not supported on Windows'));
    });

    test('non-Windows wording names the minimum native release', () {
      final e = modelFdUnsupported(isWindows: false);
      expect(e.message, contains(ModelFdApi.minimumNativeRelease));
      expect(e.message, contains('llama_dart_model_load_from_fd'));
    });

    test('pre-exit-teardown runtime names the older floor', () {
      final e = modelFdUnsupported(isWindows: false, hasExitTeardown: false);
      expect(e.message, contains('exit-teardown'));
    });
  });

  group('gpuMemoryFitSkipReason', () {
    test('Android shares memory, so the fit never applies', () {
      expect(
        gpuMemoryFitSkipReason(
          operatingSystem: 'android',
          gpuLayers: 99,
          noGpuDevice: false,
        ),
        isNotNull,
      );
    });

    test('zero GPU layers skips with the offload reason', () {
      expect(
        gpuMemoryFitSkipReason(
          operatingSystem: 'linux',
          gpuLayers: 0,
          noGpuDevice: false,
        ),
        contains('offloads no layer'),
      );
    });

    test('no GPU device skips', () {
      expect(
        gpuMemoryFitSkipReason(
          operatingSystem: 'windows',
          gpuLayers: 10,
          noGpuDevice: true,
        ),
        contains('no GPU device'),
      );
    });

    test('a Linux load with layers and a device is fitted', () {
      expect(
        gpuMemoryFitSkipReason(
          operatingSystem: 'linux',
          gpuLayers: 10,
          noGpuDevice: false,
        ),
        isNull,
      );
    });
  });

  group('gpuMemoryFitOutcome', () {
    test('zero fitted layers means CPU', () {
      expect(
        gpuMemoryFitOutcome(
          fittedLayers: 0,
          offloadableLayers: 32,
          contextReduced: false,
        ),
        GpuMemoryFitOutcome.cpu,
      );
    });

    test('default layers with full context is unchanged', () {
      expect(
        gpuMemoryFitOutcome(
          fittedLayers: gpuMemoryFitDefaultLayers,
          offloadableLayers: 32,
          contextReduced: false,
        ),
        GpuMemoryFitOutcome.unchanged,
      );
    });

    test('fewer layers than offloadable is reduced', () {
      expect(
        gpuMemoryFitOutcome(
          fittedLayers: 10,
          offloadableLayers: 32,
          contextReduced: false,
        ),
        GpuMemoryFitOutcome.reduced,
      );
    });

    test('a reduced context is reduced even with all layers', () {
      expect(
        gpuMemoryFitOutcome(
          fittedLayers: gpuMemoryFitDefaultLayers,
          offloadableLayers: 32,
          contextReduced: true,
        ),
        GpuMemoryFitOutcome.reduced,
      );
    });
  });

  group('gpuMemoryFitLogMessage', () {
    test('unchanged names the layer count and margin', () {
      final message = gpuMemoryFitLogMessage(
        const GpuMemoryFitReport(
          outcome: GpuMemoryFitOutcome.unchanged,
          modelLayers: 33,
          gpuLayers: 32,
          marginBytes: 512,
        ),
      );
      expect(message, contains('33 layers fit'));
      expect(message, contains('512-byte margin'));
    });

    test('reduced names offloaded layers and context', () {
      final message = gpuMemoryFitLogMessage(
        const GpuMemoryFitReport(
          outcome: GpuMemoryFitOutcome.reduced,
          modelLayers: 33,
          gpuLayers: 10,
          contextSize: 2048,
          marginBytes: 256,
        ),
      );
      expect(message, contains('offloading 10 of 33'));
      expect(message, contains('context 2048'));
    });

    test('cpu names the CPU fallback', () {
      final message = gpuMemoryFitLogMessage(
        const GpuMemoryFitReport(
          outcome: GpuMemoryFitOutcome.cpu,
          marginBytes: 128,
        ),
      );
      expect(message, contains('loads on the CPU'));
    });

    test('skipped carries the reason', () {
      final message = gpuMemoryFitLogMessage(
        const GpuMemoryFitReport(
          outcome: GpuMemoryFitOutcome.skipped,
          reason: 'no GPU device',
        ),
      );
      expect(message, contains('skipped: no GPU device'));
    });

    test('devices are listed with free and projected bytes', () {
      final message = gpuMemoryFitLogMessage(
        const GpuMemoryFitReport(
          outcome: GpuMemoryFitOutcome.unchanged,
          modelLayers: 33,
          marginBytes: 0,
          devices: [
            GpuMemoryFitDevice(
              name: 'Vulkan0',
              freeBytes: 1000,
              totalBytes: 8000,
              modelBytes: 500,
              contextBytes: 100,
              computeBytes: 50,
            ),
          ],
        ),
      );
      expect(message, contains('Vulkan0: 1000 bytes free, 650 projected'));
    });
  });

  group('GpuMemoryFitDevice', () {
    test('projectedBytes sums model, context and compute', () {
      const device = GpuMemoryFitDevice(
        name: 'Vulkan0',
        freeBytes: 1000,
        totalBytes: 8000,
        modelBytes: 500,
        contextBytes: 100,
        computeBytes: 50,
      );
      expect(device.projectedBytes, 650);
    });
  });
}
