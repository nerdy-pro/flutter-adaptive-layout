import 'package:flutter/widgets.dart';
import 'package:flutter_adaptive_layout/flutter_adaptive_layout.dart';

/// Each [Workload] alternates between a 500-wide layout with no keyboard
/// and the inputs defined by its scenario.
enum Scenario {
  /// Resize the screen within [ScreenSize.medium].
  screenResize(width: 550),

  /// Cross the screen breakpoint into [ScreenSize.large].
  screenSwitch(width: 650),

  /// Change the keyboard inset with the default [AdaptiveLayout].
  screenInsets(inset: 240),

  /// Have the selected [AdaptiveBuilder] read the keyboard inset.
  insetBuilder(inset: 240),

  /// Have a [ScreenSizeQualifier] select a layout by keyboard visibility.
  customQualifier(inset: 240),

  /// Resize the panel within [ScreenSize.medium].
  containerResize(container: true, width: 550),

  /// Cross the panel breakpoint into [ScreenSize.large].
  containerSwitch(container: true, width: 650),

  /// Change the keyboard inset around a fixed [AdaptiveLayout.container].
  containerInsets(container: true, inset: 240);

  const Scenario({this.container = false, this.width = 500, this.inset = 0});

  /// Whether to use [AdaptiveLayout.container] in a fixed view.
  final bool container;

  /// Logical width of the [SizedBox] on odd steps.
  final double width;

  /// Bottom [MediaQueryData.viewInsets] on odd steps.
  final double inset;
}

/// Keeps one [AdaptiveLayout] and its callbacks mounted throughout a run.
class Workload {
  /// Creates a fresh layout and counters for [scenario].
  Workload(this.scenario) {
    final small = _builder(ScreenSize.small, const Color(0xff4076cf));
    final medium = _builder(ScreenSize.medium, const Color(0xff258a74));
    final large = _builder(ScreenSize.large, const Color(0xff8a56aa));
    _layout = scenario.container
        ? AdaptiveLayout.container(
            smallBuilder: small,
            mediumBuilder: medium,
            largeBuilder: large,
          )
        : AdaptiveLayout(
            smallBuilder: small,
            mediumBuilder: medium,
            largeBuilder: large,
            qualifier: scenario == Scenario.customQualifier
                ? _InsetQualifier(this)
                : null,
          );
  }

  /// Inputs used by [build].
  final Scenario scenario;
  late final AdaptiveLayout _layout;

  /// Total [AdaptiveBuilder] calls, including the initial build.
  int builderCalls = 0;

  /// Total custom [ScreenSizeQualifier.qualify] calls, including the first.
  int qualifierCalls = 0;

  /// Most recent category observed by an [AdaptiveBuilder].
  ScreenSize? selected;

  AdaptiveBuilder _builder(ScreenSize size, Color color) => (context, _) {
        builderCalls++;
        selected = size;
        final keyboardVisible = scenario == Scenario.insetBuilder &&
            MediaQuery.of(context).viewInsets.bottom > 0;
        return ColoredBox(
          color: keyboardVisible ? const Color(0xffd48421) : color,
        );
      };

  /// Applies [step] to the inherited view and the panel's constraints.
  Widget build(int step) {
    final width = step.isOdd ? scenario.width : 500.0;
    final inset = step.isOdd ? scenario.inset : 0.0;
    return Directionality(
      key: ObjectKey(this),
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: MediaQueryData(
          size: Size(scenario.container ? 800 : width, 900),
          viewInsets: EdgeInsets.only(bottom: inset),
        ),
        // Keep the requested constraints even on a narrow host window.
        child: FittedBox(
          child: SizedBox(width: width, height: 900, child: _layout),
        ),
      ),
    );
  }
}

class _InsetQualifier extends ScreenSizeQualifier {
  const _InsetQualifier(this.workload);

  final Workload workload;

  @override
  ScreenSize qualify(BuildContext context) {
    workload.qualifierCalls++;
    return MediaQuery.of(context).viewInsets.bottom > 0
        ? ScreenSize.small
        : ScreenSize.medium;
  }
}
