import 'package:flutter/widgets.dart';
import 'package:flutter_adaptive_layout/screen_size/screen_size.dart';

/// Determines which [ScreenSize] an adaptive layout should use.
///
/// Implement this interface to classify by width, for example, instead of
/// the shortest side used by the default `BreakpointsQualifier`.
abstract class ScreenSizeQualifier {
  /// Creates a [ScreenSizeQualifier] for a custom sizing strategy.
  const ScreenSizeQualifier();

  /// Returns the [ScreenSize] for [context] on each layout build.
  ///
  /// Read inherited values such as [MediaQuery] through [context] so changes
  /// trigger a rebuild.
  ScreenSize qualify(BuildContext context);
}
