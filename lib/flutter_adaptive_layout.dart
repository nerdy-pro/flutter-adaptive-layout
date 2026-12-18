/// Adapt to screen size with [AdaptiveLayout] or to the available width with
/// [AdaptiveLayout.container].
///
/// Use [BreakpointsSetting] to customize the default thresholds for a subtree
/// or implement [ScreenSizeQualifier] to choose layouts by other criteria.
library flutter_adaptive_layout;

export 'package:flutter_adaptive_layout/layout/adaptive_layout.dart';
export 'package:flutter_adaptive_layout/qualifiers/breakpoints_qualifier.dart';
export 'package:flutter_adaptive_layout/qualifiers/screen_size_qualifier.dart';
export 'package:flutter_adaptive_layout/screen_size/screen_size.dart';
