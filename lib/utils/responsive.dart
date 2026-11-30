import 'dart:ui' show Size;

/// Minimum window width (logical pixels) for the master-detail split layout.
///
/// This is Material's "expanded" breakpoint. Tablets in landscape are wider
/// than this; portrait tablets are narrower.
const double splitViewMinWidth = 840;

/// Minimum window height (logical pixels) for the split layout.
///
/// Tablets in landscape are at least ~600dp tall (minus system bars), while
/// phones in landscape are under ~500dp. Keeping the threshold below 600
/// tolerates devices whose window excludes the status and navigation bars.
const double splitViewMinHeight = 500;

/// Whether the category screen should use the master-detail split layout.
///
/// Only tablets in landscape get the split. `shortestSide` is deliberately
/// not used: on a tablet in landscape the shortest side is the height, which
/// can fall below the 600dp tablet threshold once system bars are subtracted.
bool shouldUseSplitLayout(Size size) {
  return size.width > size.height &&
      size.width >= splitViewMinWidth &&
      size.height >= splitViewMinHeight;
}
