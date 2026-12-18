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
  Widget build(BuildContext context) => _LayoutSelector(this);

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

class _BuilderKey extends ValueKey<ScreenSize> {
  const _BuilderKey(super.value);
}

class _LayoutSelector extends StatefulWidget {
  const _LayoutSelector(this.layout);

  final AdaptiveLayout layout;

  @override
  State<_LayoutSelector> createState() => _LayoutSelectorState();
}

class _LayoutSelectorState extends State<_LayoutSelector> {
  // Keep the output mounted when a different dependency reader takes over.
  final _contentKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
    final strategy = layout.qualifier ?? const BreakpointsQualifier();

    // A new element drops the previous builder's inherited subscriptions.
    Widget buildFor(ScreenSize size) => Builder(
          key: _BuilderKey(size),
          builder: (context) => KeyedSubtree(
            key: _contentKey,
            child: layout._buildLayout(context, size),
          ),
        );

    // Custom strategies (including subclasses) can read arbitrary dependencies.
    if (strategy.runtimeType != BreakpointsQualifier) {
      return Builder(
        key: ValueKey(strategy.runtimeType),
        builder: (context) => buildFor(strategy.qualify(context)),
      );
    }
    return _BreakpointSelector(layout, buildFor);
  }
}

// Keep the MediaQuery subscription scoped to the built-in strategy.
class _BreakpointSelector extends StatefulWidget {
  const _BreakpointSelector(this.layout, this.buildFor);

  final AdaptiveLayout layout;
  final Widget Function(ScreenSize) buildFor;

  @override
  State<_BreakpointSelector> createState() => _BreakpointSelectorState();
}

class _BreakpointSelectorState extends State<_BreakpointSelector> {
  AdaptiveLayout? _layout;
  Size? _size;
  num? _small;
  num? _medium;
  late Widget _builder;

  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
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
      _builder = widget.buildFor(screenSize);
    }
    return _builder;
  }
}
