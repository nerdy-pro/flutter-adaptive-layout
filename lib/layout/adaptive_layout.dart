import 'package:flutter/rendering.dart' show BoxHitTestResult, RenderProxyBox;
import 'package:flutter/widgets.dart';
import 'package:flutter_adaptive_layout/qualifiers/screen_size_qualifier.dart';
import 'package:flutter_adaptive_layout/screen_size/screen_size.dart';
import 'package:flutter_adaptive_layout/src/breakpoints.dart';

/// Builds the layout for one [ScreenSize].
///
/// The selected builder receives its own [BuildContext] below [AdaptiveLayout]
/// and the [AdaptiveLayout.child], which may be null.
typedef AdaptiveBuilder = Widget Function(BuildContext context, Widget? child);

/// Selects a builder for the current [ScreenSize].
///
/// By default, [BreakpointsQualifier] measures the shortest side of the view.
/// Use [AdaptiveLayout.container] to adapt to a panel's available width.
/// Set [transitionDuration] to fade in a new layout when its category changes.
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
  ///
  /// Switching between two sizes without builders keeps the same fallback
  /// child in place, even when [transitionDuration] enables a fade.
  final Widget? child;

  /// Builds the layout for [ScreenSize.large].
  final AdaptiveBuilder? largeBuilder;

  /// Builds the layout for [ScreenSize.medium].
  final AdaptiveBuilder? mediumBuilder;

  /// Builds the layout for [ScreenSize.small].
  final AdaptiveBuilder? smallBuilder;

  /// Determines the [ScreenSize] for screen-based layouts.
  ///
  /// Defaults to [BreakpointsQualifier]. Always null for
  /// [AdaptiveLayout.container].
  final ScreenSizeQualifier? qualifier;

  /// How long to fade in a newly selected [ScreenSize].
  ///
  /// The first layout appears immediately. Enabling transitions fades in the
  /// layout only if the [ScreenSize] changes in the same update. The default
  /// [Duration.zero] and a disabled [TickerMode] both switch layouts immediately.
  ///
  /// For a positive duration, the nearest [MediaQuery] takes precedence over
  /// the platform's motion setting. If [MediaQueryData.disableAnimations] is
  /// true, the layout appears immediately. Otherwise the fade uses the full
  /// duration. Without a [MediaQuery], the platform's motion setting applies.
  ///
  /// A positive duration adds a [FadeTransition] from the first build, even
  /// when reduced motion skips the fade. Each builder and the fallback [child]
  /// must provide a box widget. When using [Expanded] in an outer [Row] or
  /// [Column], place it around [AdaptiveLayout] so the flex can read its
  /// parent data. In [CustomScrollView.slivers], wrap the layout in a
  /// [SliverToBoxAdapter].
  ///
  /// Only the incoming layout stays mounted, so a shared [child] can safely
  /// use a [GlobalKey]. Changes within a category leave a running fade alone.
  /// Another category change restarts the fade for the latest layout.
  ///
  /// The incoming layout ignores new pointer hits while fully transparent.
  /// It becomes interactive as soon as the fade makes it visible.
  final Duration transitionDuration;

  /// The opacity curve for each fade enabled by [transitionDuration].
  ///
  /// Defaults to [Curves.easeOut]. Opacity stays between zero and one even
  /// for curves that overshoot.
  final Curve transitionCurve;

  final bool _useContainerWidth;
  final num? _smallBreakpoint;
  final num? _mediumBreakpoint;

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
    this.transitionDuration = Duration.zero,
    this.transitionCurve = Curves.easeOut,
  })  : _useContainerWidth = false,
        _smallBreakpoint = null,
        _mediumBreakpoint = null;

  /// Chooses a layout using the width available from the parent.
  ///
  /// A [LayoutBuilder] compares [BoxConstraints.maxWidth] in logical pixels
  /// against the inclusive breakpoints. Height does not affect the choice.
  /// An unbounded width selects [ScreenSize.large]. To limit the width in a
  /// horizontal scroll view, wrap this widget in a [SizedBox] with a width.
  ///
  /// [LayoutBuilder] requires box widgets from the builders and fallback
  /// [child], even with [transitionDuration] set to [Duration.zero]. When
  /// using [Expanded] in an outer [Row] or [Column], place it around this
  /// layout so the flex can read its parent data. In [CustomScrollView.slivers],
  /// wrap this layout in a [SliverToBoxAdapter].
  ///
  /// [LayoutBuilder] cannot report intrinsic dimensions. Under [IntrinsicWidth],
  /// wrap this layout in a [SizedBox] with a fixed width.
  ///
  /// [smallBreakpoint] and [mediumBreakpoint] independently override the
  /// nearest [BreakpointsSetting]. The defaults are 400 and 600 respectively.
  /// Invalid pairs throw [ArgumentError] as described by [BreakpointsQualifier].
  /// If the matching builder is absent, the layout uses [child] or throws
  /// [UnimplementedError].
  const AdaptiveLayout.container({
    super.key,
    this.largeBuilder,
    this.mediumBuilder,
    this.smallBuilder,
    this.child,
    this.transitionDuration = Duration.zero,
    this.transitionCurve = Curves.easeOut,
    num? smallBreakpoint,
    num? mediumBreakpoint,
  })  : qualifier = null,
        _useContainerWidth = true,
        _smallBreakpoint = smallBreakpoint,
        _mediumBreakpoint = mediumBreakpoint;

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

class _LayoutSelector extends StatefulWidget {
  const _LayoutSelector(this.layout);

  final AdaptiveLayout layout;

  @override
  State<_LayoutSelector> createState() => _LayoutSelectorState();
}

class _LayoutSelectorState extends State<_LayoutSelector> {
  // Keep the output mounted when a different dependency reader takes over.
  final _contentKey = GlobalKey();
  // Keep the fade across sizing strategy changes, only when opted in.
  late final _fadeKey = GlobalKey();
  // The selector outlives the fade when transitions are disabled.
  ScreenSize? _lastSize;

  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;

    Widget buildFor(ScreenSize size) {
      final previousSize = _lastSize;
      _lastSize = size;
      final builder = layout._builderFor(size);
      final selection = _DependencyReader(
        size: size,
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
      if (layout.transitionDuration <= Duration.zero) return selection;
      return _CategoryFade(
        key: _fadeKey,
        categoryChanged: previousSize != null && previousSize != size,
        layout: layout,
        child: selection,
      );
    }

    if (layout._useContainerWidth) {
      // On Flutter 3.3.9 a descendant can rebuild on inherited changes before
      // LayoutBuilder runs. Read the thresholds and width in the same pass.
      return LayoutBuilder(
        builder: (context, constraints) => _BreakpointSelector(
          layout,
          buildFor,
          containerWidth: constraints.maxWidth,
          containerBreakpoints: ResolvedBreakpoints.from(
            context,
            smallBreakpoint: layout._smallBreakpoint,
            mediumBreakpoint: layout._mediumBreakpoint,
          ),
        ),
      );
    }

    // Custom strategies (including subclasses) can read arbitrary dependencies.
    final strategy = layout.qualifier;
    if (strategy != null && strategy.runtimeType != BreakpointsQualifier) {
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

// A single live subtree allows builders to share a globally keyed child.
// Read motion preferences here so they never subscribe the selected builder.
class _CategoryFade extends StatefulWidget {
  const _CategoryFade({
    required super.key,
    required this.categoryChanged,
    required this.layout,
    required this.child,
  });

  final bool categoryChanged;
  final AdaptiveLayout layout;
  final Widget child;

  @override
  State<_CategoryFade> createState() => _CategoryFadeState();
}

class _CategoryFadeState extends State<_CategoryFade>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _opacity = AnimationController(
    vsync: this,
    value: 1,
    // _enabled already resolves reduced motion. The controller's default
    // behavior would shorten the fade even when MediaQuery allows it.
    animationBehavior: AnimationBehavior.preserve,
  );
  bool _observingPlatform = false;
  bool _firstBuild = true;

  bool get _enabled =>
      // Flutter 3.3.9 predates TickerMode.valuesOf.
      // ignore: deprecated_member_use
      TickerMode.of(context) &&
      !(MediaQuery.maybeOf(context)?.disableAnimations ??
          WidgetsBinding.instance.disableAnimations);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A standalone container can have no MediaQuery to report a change in
    // motion preference while the fade is running.
    final needsObserver = MediaQuery.maybeOf(context) == null;
    if (needsObserver != _observingPlatform) {
      _observingPlatform = needsObserver;
      if (needsObserver) {
        WidgetsBinding.instance.addObserver(this);
      } else {
        WidgetsBinding.instance.removeObserver(this);
      }
    }
    if (!_enabled) {
      if (_opacity.isAnimating) _opacity.value = 1;
    } else if (_firstBuild && widget.categoryChanged) {
      _startFade();
    }
    _firstBuild = false;
  }

  @override
  void didChangeAccessibilityFeatures() {
    if (WidgetsBinding.instance.disableAnimations && _opacity.isAnimating) {
      _opacity.value = 1;
    }
  }

  @override
  void didUpdateWidget(_CategoryFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.categoryChanged && _enabled) _startFade();
  }

  void _startFade() {
    _opacity
      ..reset()
      ..animateTo(
        1,
        duration: widget.layout.transitionDuration,
        curve: widget.layout.transitionCurve,
      );
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _opacity,
        child: _FadeHitTest(opacity: _opacity, child: widget.child),
      );

  @override
  void dispose() {
    if (_observingPlatform) WidgetsBinding.instance.removeObserver(this);
    _opacity.dispose();
    super.dispose();
  }
}

// FadeTransition still hit-tests transparent children. Check the paint alpha
// on each hit test so the fade needs no extra listener or widget rebuilds.
class _FadeHitTest extends SingleChildRenderObjectWidget {
  const _FadeHitTest({required this.opacity, required super.child});

  final Animation<double> opacity;

  @override
  _RenderFadeHitTest createRenderObject(BuildContext context) =>
      _RenderFadeHitTest(opacity);

  @override
  void updateRenderObject(
      BuildContext context, _RenderFadeHitTest renderObject) {
    renderObject.opacity = opacity;
  }
}

class _RenderFadeHitTest extends RenderProxyBox {
  _RenderFadeHitTest(this.opacity);

  Animation<double> opacity;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      Color.getAlphaFromOpacity(opacity.value) > 0 &&
      super.hitTest(result, position: position);
}

// Flutter keeps inherited dependencies until the reading element deactivates.
// Only replace that element if it actually subscribed. This keeps fallbacks
// in place across sizes and avoids moving the output for fresh inline builders.
class _DependencyReader extends StatefulWidget {
  const _DependencyReader({
    super.key,
    this.size,
    required this.source,
    required this.builder,
  });

  final ScreenSize? size;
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
    // A shared builder can read different inherited values at each size.
    if (_subscribed &&
        (oldWidget.source != widget.source || oldWidget.size != widget.size)) {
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

// Keep the MediaQuery subscription scoped to screen-based sizing.
class _BreakpointSelector extends StatefulWidget {
  const _BreakpointSelector(
    this.layout,
    this.buildFor, {
    this.containerWidth,
    this.containerBreakpoints,
  }) : assert((containerWidth == null) == (containerBreakpoints == null));

  final AdaptiveLayout layout;
  final Widget Function(ScreenSize) buildFor;
  final double? containerWidth;
  final ResolvedBreakpoints? containerBreakpoints;

  @override
  State<_BreakpointSelector> createState() => _BreakpointSelectorState();
}

class _BreakpointSelectorState extends State<_BreakpointSelector> {
  AdaptiveLayout? _layout;
  Size? _viewSize;
  double? _containerWidth;
  ResolvedBreakpoints? _inputs;
  late Widget _builder;

  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
    // Only screen layouts subscribe to MediaQuery. Track the full view size
    // for those layouts, and only the available width for containers.
    final width = widget.containerWidth;
    final viewSize = width == null ? MediaQuery.of(context).size : null;
    final qualifier = layout.qualifier as BreakpointsQualifier?;
    final inputs = widget.containerBreakpoints ??
        ResolvedBreakpoints.from(
          context,
          smallBreakpoint: qualifier?.smallBreakpoint,
          mediumBreakpoint: qualifier?.mediumBreakpoint,
        );
    if (!identical(layout, _layout) ||
        viewSize != _viewSize ||
        width != _containerWidth ||
        !inputs.matches(_inputs)) {
      final extent = width ?? viewSize!.shortestSide;
      _builder = widget.buildFor(inputs.classify(extent));
      _layout = layout;
      _viewSize = viewSize;
      _containerWidth = width;
      _inputs = inputs;
    }
    return _builder;
  }
}
