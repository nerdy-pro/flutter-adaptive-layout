import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'scenarios.dart';

const _warmup = 30;
const _updates = 120;

/// Runs the layout workloads in a native Flutter profile build.
Future<void> main() async {
  try {
    if (!kProfileMode) {
      throw StateError('Run the benchmark with --profile.');
    }
    final binding = WidgetsFlutterBinding.ensureInitialized();
    // A framework error can otherwise leave the benchmark timing ErrorWidget.
    FlutterError.onError = (details) {
      stderr.writeln(details);
      exit(1);
    };
    final scene = ValueNotifier<Widget>(const SizedBox.shrink());
    runApp(ValueListenableBuilder<Widget>(
      valueListenable: scene,
      builder: (_, child, __) => child,
    ));
    await binding.waitUntilFirstFrameRasterized.timeout(
      const Duration(seconds: 30),
    );

    final view = binding.platformDispatcher.views.single;
    final size = view.physicalSize;
    stderr.writeln('Host view ${size.width.toInt()}x${size.height.toInt()} px, '
        'pixel ratio ${view.devicePixelRatio}, ${view.display.refreshRate} Hz');
    stdout.writeln('scenario,frames,builder_calls,custom_qualifier_calls,'
        'build_p50_us,build_p95_us,raster_p50_us,raster_p95_us,'
        'total_p50_us,total_p95_us');
    for (final scenario in Scenario.values) {
      await _measure(scene, Workload(scenario)).timeout(
        const Duration(seconds: 30),
      );
    }
    await stdout.flush();
    exit(0);
  } catch (error, stack) {
    stderr.writeln('$error\n$stack');
    await stderr.flush();
    exit(1);
  }
}

Future<void> _measure(ValueNotifier<Widget> scene, Workload workload) async {
  final binding = SchedulerBinding.instance;
  for (var step = 0; step <= _warmup; step++) {
    scene.value = workload.build(step);
    await binding.endOfFrame;
  }
  final builders = workload.builderCalls;
  final qualifiers = workload.qualifierCalls;

  // Raster reports arrive in batches. Match the exact update frames so a
  // delayed warmup report cannot displace a measured frame.
  final pending = <int>{};
  final samples = <FrameTiming>[];
  final complete = Completer<void>();
  void collect(List<FrameTiming> batch) {
    for (final timing in batch) {
      if (pending.remove(timing.frameNumber)) {
        samples.add(timing);
        if (samples.length == _updates) complete.complete();
      }
    }
  }

  binding.addTimingsCallback(collect);
  try {
    var previous = -1;
    for (var i = 1; i <= _updates; i++) {
      scene.value = workload.build(_warmup + i);
      await binding.endOfFrame;
      final id = binding.platformDispatcher.frameData.frameNumber;
      if (id <= previous) throw StateError('Invalid frame number $id');
      pending.add(id);
      previous = id;
    }
    await complete.future.timeout(const Duration(seconds: 5), onTimeout: () {
      throw StateError('${workload.scenario.name} missing ${pending.length} '
          'of $_updates frame timings.');
    });
  } finally {
    binding.removeTimingsCallback(collect);
  }

  // Nearest-rank percentiles, in microseconds.
  String percentiles(Duration Function(FrameTiming) duration) {
    final times = samples.map((t) => duration(t).inMicroseconds).toList()
      ..sort();
    int rank(double p) => times[(p * times.length).ceil() - 1];
    return '${rank(0.50)},${rank(0.95)}';
  }

  stdout.writeln([
    workload.scenario.name,
    samples.length,
    workload.builderCalls - builders,
    workload.qualifierCalls - qualifiers,
    percentiles((t) => t.buildDuration),
    percentiles((t) => t.rasterDuration),
    percentiles((t) => t.totalSpan),
  ].join(','));
}
