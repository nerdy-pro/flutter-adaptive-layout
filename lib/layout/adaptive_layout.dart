import 'package:flutter/widgets.dart';
import 'package:flutter_adaptive_layout/qualifiers/screen_size_qualifier.dart';
import 'package:flutter_adaptive_layout/screen_size/screen_size.dart';
import 'package:flutter_adaptive_layout/src/breakpoints.dart';

/// Builds the layout for one [ScreenSize].
///
/// The selected builder receives its own [BuildContext] below [AdaptiveLayout]
/// and the [AdaptiveLayout.child], which may be null.
typedef AdaptiveBuilder = Widget Function(BuildContext context, Widget? child);

/// Selects a builder for the [ScreenSize] returned by [qualifier].
///
/// With [BreakpointsQualifier], changes to unrelated [MediaQuery] properties
/// such as keyboard insets only rebuild the selected builder if it depends
/// on those properties itself. A replacement builder or custom qualifier
/// establishes its own inherited dependencies.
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

  AdaptiveBuilder? _builderFor(ScreenSize screenSize) {
    switch (screenSize) {
      case ScreenSize.small:
        return smallBuilder;
      case ScreenSize.medium:
        return mediumBuilder;
      case ScreenSize.large:
        return largeBuilder;
    }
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

    Widget buildFor(ScreenSize size) {
      final builder = layout._builderFor(size);
      return _DependencyReader(
        key: _BuilderKey(size),
        source: builder,
        builder: (context) {
          final child = builder?.call(context, layout.child) ?? layout.child;
          if (child == null) {
            throw UnimplementedError(
                'Either a builder or child for screen size of $size should return a value');
          }
          return KeyedSubtree(key: _contentKey, child: child);
        },
      );
    }

    // Custom strategies (including subclasses) can read arbitrary dependencies.
    if (strategy.runtimeType != BreakpointsQualifier) {
      return _DependencyReader(
        key: ValueKey(strategy.runtimeType),
        // Even equal instances can read different inherited values.
        source: ObjectKey(strategy),
        builder: (context) => buildFor(strategy.qualify(context)),
      );
    }
    return _BreakpointSelector(layout, buildFor);
  }
}

// Flutter keeps inherited dependencies until the reading element deactivates.
// Only replace that element if it actually subscribed, so fresh inline
// callbacks without dependencies don't move the output on every parent build.
class _DependencyReader extends StatefulWidget {
  const _DependencyReader({
    required super.key,
    required this.source,
    required this.builder,
  });

  final Object? source;
  final WidgetBuilder builder;

  @override
  State<_DependencyReader> createState() => _DependencyReaderState();
}

class _DependencyReaderState extends State<_DependencyReader> {
  Key? _key;
  bool _subscribed = false;

  @override
  void didUpdateWidget(_DependencyReader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_subscribed && oldWidget.source != widget.source) {
      _key = UniqueKey();
      _subscribed = false;
    }
  }

  @override
  Widget build(BuildContext context) => _TrackingBuilder(
        key: _key,
        builder: widget.builder,
        onRead: () => _subscribed = true,
      );
}

class _TrackingBuilder extends Builder {
  const _TrackingBuilder({
    super.key,
    required super.builder,
    required this.onRead,
  });

  final VoidCallback onRead;

  @override
  StatelessElement createElement() => _TrackingElement(this);
}

class _TrackingElement extends StatelessElement {
  _TrackingElement(_TrackingBuilder super.widget);

  @override
  InheritedWidget dependOnInheritedElement(InheritedElement ancestor,
      {Object? aspect}) {
    (widget as _TrackingBuilder).onRead();
    return super.dependOnInheritedElement(ancestor, aspect: aspect);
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
  ResolvedBreakpoints? _inputs;
  late Widget _builder;

  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
    // Flutter 3.3 lacks MediaQuery.sizeOf. Filter unrelated notifications
    // here while the Builder tracks its own inherited dependencies.
    final qualifier = (layout.qualifier as BreakpointsQualifier?) ??
        const BreakpointsQualifier();
    final inputs = ResolvedBreakpoints.from(context, qualifier);
    if (!identical(layout, _layout) || !inputs.matches(_inputs)) {
      _builder = widget.buildFor(inputs.screenSize);
      _layout = layout;
      _inputs = inputs;
    }
    return _builder;
  }
}
