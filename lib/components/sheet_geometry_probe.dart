import 'package:flutter/widgets.dart';

import 'tab_bar.dart' show CNTabBarRouteObserver;

/// Invisible widget that publishes its own global rect to
/// [CNTabBarRouteObserver.topModalRect] each frame, then clears it on
/// dispose. Wrap the body of a sheet or popup with it to opt that sheet into
/// position-aware hiding: only the native views the sheet covers are
/// removed, not every one on the page under it.
///
/// The rect is read after each frame, so a drag-to-dismiss is followed
/// within one frame.
class CNSheetGeometryProbe extends StatefulWidget {
  /// Wraps [child] with a transparent per-frame geometry publisher.
  const CNSheetGeometryProbe({super.key, required this.child});

  /// The sheet body. Untouched — the probe adds no UI, constraints, or
  /// gestures.
  final Widget child;

  @override
  State<CNSheetGeometryProbe> createState() => _CNSheetGeometryProbeState();
}

class _CNSheetGeometryProbeState extends State<CNSheetGeometryProbe> {
  Rect? _lastPublished;
  bool _scheduled = false;

  @override
  void initState() {
    super.initState();
    _scheduleMeasure();
  }

  @override
  void dispose() {
    // Clear the published rect so host-page CN-widgets re-evaluate (and
    // remount, if appropriate) once the sheet is gone.
    if (CNTabBarRouteObserver.topModalRect.value == _lastPublished) {
      CNTabBarRouteObserver.publishTopModalRect(null);
    }
    super.dispose();
  }

  void _scheduleMeasure() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      _measure();
      // Re-arm for the next frame so we keep tracking drag updates.
      _scheduleMeasure();
    });
  }

  void _measure() {
    final ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return;
    final rect = ro.localToGlobal(Offset.zero) & ro.size;
    if (rect != _lastPublished) {
      _lastPublished = rect;
      CNTabBarRouteObserver.publishTopModalRect(rect);
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
