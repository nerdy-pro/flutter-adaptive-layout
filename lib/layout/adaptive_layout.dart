import 'package:flutter/widgets.dart';
import 'package:flutter_adaptive_layout/qualifiers/breakpoints_qualifier.dart';
import 'package:flutter_adaptive_layout/qualifiers/screen_size_qualifier.dart';
import 'package:flutter_adaptive_layout/screen_size/screen_size.dart';

/// Builds the layout for one [ScreenSize].
///
/// The selected builder receives the [BuildContext] of the [AdaptiveLayout]
/// and its [AdaptiveLayout.child], which may be null.
typedef AdaptiveBuilder = Widget Function(BuildContext context, Widget? child);

/// Selects a builder for the [ScreenSize] returned by [qualifier].
///
/// The selected builder receives [child]. Changing the widgets around [child]
/// can cause Flutter to recreate its [State]. To preserve input, keep the data
/// above [AdaptiveLayout] or give the child a stable [GlobalKey] so it can
/// move between layouts in the same frame.
class AdaptiveLayout extends StatelessWidget {
  /// The widget passed to the selected [AdaptiveBuilder] or used as a fallback.
  final Widget? child;

  /// Builds the layout for [ScreenSize.large].
  final AdaptiveBuilder? largeBuilder;

  /// Builds the layout for [ScreenSize.medium].
  final AdaptiveBuilder? mediumBuilder;

  /// Builds the layout for [ScreenSize.small].
  final AdaptiveBuilder? smallBuilder;

  /// Determines the [ScreenSize]. Defaults to [BreakpointsQualifier].
  final ScreenSizeQualifier? qualifier;

  /// Creates an adaptive layout with optional builders for each [ScreenSize].
  ///
  /// Provide [child] as a fallback for any size without a builder. Otherwise,
  /// [build] throws [UnimplementedError] when that size is selected.
  const AdaptiveLayout({
    super.key,
    this.largeBuilder,
    this.mediumBuilder,
    this.smallBuilder,
    this.child,
    this.qualifier,
  });

  /// Calls the matching builder or returns [child] if that builder is absent.
  ///
  /// Throws [UnimplementedError] if both are missing, even if a builder for
  /// another [ScreenSize] is available.
  @override
  Widget build(BuildContext context) {
    final screenSize = (qualifier ?? BreakpointsQualifier()).qualify(context);
    final Widget? result;
    switch (screenSize) {
      case ScreenSize.small:
        result = smallBuilder?.call(context, child) ?? child;
        break;
      case ScreenSize.medium:
        result = mediumBuilder?.call(context, child) ?? child;
        break;
      case ScreenSize.large:
        result = largeBuilder?.call(context, child) ?? child;
        break;
    }
    if (result == null) {
      throw UnimplementedError(
          'Either a builder or child for screen size of $screenSize should return a value');
    }
    return result;
  }
}
