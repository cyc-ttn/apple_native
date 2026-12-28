import 'package:flutter/foundation.dart';

/// Throws [UnsupportedError] unless the app runs on a platform [component]
/// has a native view for.
///
/// This package draws nothing itself: every component is a native UIKit or
/// AppKit view, so there is no fallback to show on Android, the web, Windows
/// or Linux. Components that exist on one Apple platform only pass
/// `iOS: false` or `macOS: false`.
void requireApplePlatform(
  String component, {
  bool iOS = true,
  bool macOS = true,
}) {
  if (!kIsWeb) {
    if (iOS && defaultTargetPlatform == TargetPlatform.iOS) return;
    if (macOS && defaultTargetPlatform == TargetPlatform.macOS) return;
  }
  final supported = [if (iOS) 'iOS', if (macOS) 'macOS'].join(' and ');
  throw UnsupportedError(
    '$component is only available on $supported '
    '(running on ${kIsWeb ? 'web' : defaultTargetPlatform.name}).',
  );
}
