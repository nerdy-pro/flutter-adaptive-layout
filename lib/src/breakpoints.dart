import 'package:flutter/widgets.dart';
import 'package:flutter_adaptive_layout/qualifiers/screen_size_qualifier.dart';
import 'package:flutter_adaptive_layout/screen_size/screen_size.dart';

const _defaultSmallBreakpoint = 400;
const _defaultMediumBreakpoint = 600;

/// Classifies the shortest side of the [MediaQuery] size in logical pixels.
///
/// By default, a shortest side up to 400 is [ScreenSize.small], one above
/// 400 and up to 600 is [ScreenSize.medium], and one above 600 is
/// [ScreenSize.large]. Fractional values are compared without rounding.
///
/// Each breakpoint comes from the constructor, then the nearest
/// [BreakpointsSetting], then the default for that breakpoint.
/// Both resolved values must be finite and satisfy
/// `0 <= smallBreakpoint <= mediumBreakpoint`. Equal values skip
/// [ScreenSize.medium], with the shared boundary belonging to [ScreenSize.small].
class BreakpointsQualifier extends ScreenSizeQualifier {
  /// Overrides the inclusive upper bound for [ScreenSize.small].
  final num? smallBreakpoint;

  /// Overrides the inclusive upper bound for [ScreenSize.medium].
  final num? mediumBreakpoint;

  /// Creates a qualifier with optional overrides for [BreakpointsSetting].
  const BreakpointsQualifier({
    this.smallBreakpoint,
    this.mediumBreakpoint,
  });

  /// Returns the [ScreenSize] for the shortest side of the current view.
  ///
  /// Throws [ArgumentError] if the resolved breakpoints are negative,
  /// non-finite, or in descending order.
  @override
  ScreenSize qualify(BuildContext context) =>
      ResolvedBreakpoints.from(context, this).screenSize;
}

/// Captures the view size and effective thresholds for [BreakpointsQualifier].
class ResolvedBreakpoints {
  final Size _size;
  final num _small;
  final num _medium;

  const ResolvedBreakpoints._(this._size, this._small, this._medium);

  /// Reads [MediaQuery] and [BreakpointsSetting] once for this selection.
  factory ResolvedBreakpoints.from(
      BuildContext context, BreakpointsQualifier qualifier) {
    final size = MediaQuery.of(context).size;
    final settings = BreakpointsSetting._maybeOf(context);
    return ResolvedBreakpoints._(
      size,
      qualifier.smallBreakpoint ??
          settings?.smallScreenBreakpoint ??
          _defaultSmallBreakpoint,
      qualifier.mediumBreakpoint ??
          settings?.mediumScreenBreakpoint ??
          _defaultMediumBreakpoint,
    );
  }

  /// Compares the full [Size] so even a same-category resize rebuilds.
  bool matches(ResolvedBreakpoints? other) =>
      other != null &&
      _size == other._size &&
      _small == other._small &&
      _medium == other._medium;

  /// Validates the effective thresholds and classifies the [Size.shortestSide].
  ScreenSize get screenSize {
    final shortestSide = _size.shortestSide;
    final smallBreakpoint = _small;
    final mediumBreakpoint = _medium;
    if (!smallBreakpoint.isFinite ||
        !mediumBreakpoint.isFinite ||
        smallBreakpoint < 0 ||
        smallBreakpoint > mediumBreakpoint) {
      throw ArgumentError(
        'Resolved breakpoints must be finite and non-negative with '
        'smallBreakpoint <= mediumBreakpoint. Got '
        'smallBreakpoint=$smallBreakpoint, mediumBreakpoint=$mediumBreakpoint.',
      );
    }

    if (shortestSide <= smallBreakpoint) {
      return ScreenSize.small;
    }
    if (shortestSide <= mediumBreakpoint) {
      return ScreenSize.medium;
    }
    return ScreenSize.large;
  }
}

/// Provides inherited breakpoints for [BreakpointsQualifier].
///
/// [BreakpointsQualifier.qualify] validates the effective pair after applying
/// any per-widget overrides.
class BreakpointsSetting extends InheritedWidget {
  /// The inclusive upper bound for [ScreenSize.small] in logical pixels.
  final num smallScreenBreakpoint;

  /// The inclusive upper bound for [ScreenSize.medium] in logical pixels.
  final num mediumScreenBreakpoint;

  /// Supplies both breakpoints to descendants of [child].
  const BreakpointsSetting({
    super.key,
    required super.child,
    required this.smallScreenBreakpoint,
    required this.mediumScreenBreakpoint,
  });

  /// Notifies dependents when either breakpoint differs from [oldWidget].
  @override
  bool updateShouldNotify(BreakpointsSetting oldWidget) {
    return oldWidget.smallScreenBreakpoint != smallScreenBreakpoint ||
        oldWidget.mediumScreenBreakpoint != mediumScreenBreakpoint;
  }

  static BreakpointsSetting? _maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<BreakpointsSetting>();
  }
}
