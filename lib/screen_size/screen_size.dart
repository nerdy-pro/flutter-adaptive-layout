/// The layout category selected for a screen or container.
///
/// Screen layouts use the shortest side by default. Container layouts use
/// the maximum available width. Both measurements are in logical pixels.
enum ScreenSize {
  /// The smallest layout category, up to 400 by default.
  small,

  /// The middle category, above 400 and up to 600 by default.
  medium,

  /// The largest category, above 600 by default.
  large,
}
