/// The layout category selected by a screen size qualifier.
///
/// The default qualifier measures the shortest side in logical pixels.
enum ScreenSize {
  /// The smallest layout category, up to 400 by default.
  small,

  /// The middle category, above 400 and up to 600 by default.
  medium,

  /// The largest category, above 600 by default.
  large,
}
