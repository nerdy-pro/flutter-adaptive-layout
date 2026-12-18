import 'package:flutter/widgets.dart';
import 'package:flutter_adaptive_layout/qualifiers/breakpoints_qualifier.dart';
import 'package:flutter_adaptive_layout/qualifiers/screen_size_qualifier.dart';
import 'package:flutter_adaptive_layout/screen_size/screen_size.dart';

/// Builds the layout for one [ScreenSize].
///
/// The selected builder receives its own [BuildContext] below [AdaptiveLayout]
/// and the [AdaptiveLayout.child], which may be null.
typedef AdaptiveBuilder = Widget Function(BuildContext context, Widget? child);

/// Selects a builder for the [ScreenSize] returned by [qualifier].
///
/// With [BreakpointsQualifier], changes to unrelated [MediaQuery] properties
/// such as keyboard insets only rebuild the selected builder if it depends
/// on those properties itself.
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
    final strategy = qualifier;
    // Subclasses can use arbitrary dependencies, just like other custom
    // qualifiers. Let them read those dependencies from the original context.
    final customSize =
        strategy == null || strategy.runtimeType == BreakpointsQualifier
            ? null
            : strategy.qualify(context);
    return _LayoutSelector(this, customSize);
  }

  Widget _buildLayout(BuildContext context, ScreenSize screenSize) {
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

class _LayoutSelector extends StatefulWidget {
  const _LayoutSelector(this.layout, this.customSize);

  final AdaptiveLayout layout;
  final ScreenSize? customSize;

  @override
  State<_LayoutSelector> createState() => _LayoutSelectorState();
}

class _LayoutSelectorState extends State<_LayoutSelector> {
  AdaptiveLayout? _layout;
  Size? _size;
  num? _small;
  num? _medium;
  Builder? _builder;

  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
    final customSize = widget.customSize;
    if (customSize != null) {
      _layout = null;
      _builder = null;
      return Builder(
          builder: (context) => layout._buildLayout(context, customSize));
    }

    // Flutter 3.3 lacks MediaQuery.sizeOf. Filter unrelated notifications
    // here while the Builder tracks its own inherited dependencies.
    final size = MediaQuery.of(context).size;
    final settings =
        context.dependOnInheritedWidgetOfExactType<BreakpointsSetting>();
    final qualifier = (layout.qualifier as BreakpointsQualifier?) ??
        const BreakpointsQualifier();
    final small = qualifier.smallBreakpoint ?? settings?.smallScreenBreakpoint;
    final medium =
        qualifier.mediumBreakpoint ?? settings?.mediumScreenBreakpoint;
    if (!identical(layout, _layout) ||
        size != _size ||
        small != _small ||
        medium != _medium) {
      final screenSize = qualifier.qualify(context);
      _layout = layout;
      _size = size;
      _small = small;
      _medium = medium;
      _builder = Builder(
        builder: (context) => layout._buildLayout(context, screenSize),
      );
    }
    return _builder!;
  }
}
