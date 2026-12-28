import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// The major version of the running iOS or macOS.
///
/// The package requires iOS 26 or macOS 26, so every component is native and
/// Liquid Glass is always there. The version is for what later systems add
/// (iOS 27 features) and what a single system gets wrong (an iOS 26-only
/// workaround). It is read once, on first use, with no set-up call.
///
/// ```dart
/// if ((PlatformVersion.iosVersion ?? 0) >= 27) { ... }
/// ```
class PlatformVersion {
  static int? _cachedIOSVersion;
  static int? _cachedMacOSVersion;
  static bool _isInitialized = false;

  /// Reads the version if it has not been read yet.
  ///
  /// Called by the accessors; safe to call more than once.
  static void ensureInitialized() {
    if (_isInitialized) return;
    final version = _readMajorVersion();
    if (Platform.isIOS) {
      _cachedIOSVersion = version;
    } else if (Platform.isMacOS) {
      _cachedMacOSVersion = version;
    }
    _isInitialized = true;
  }

  /// Parses the major version out of "Version 26.1 (Build 25B5042k)".
  ///
  /// An unreadable string counts as 26, the oldest system the package runs
  /// on.
  static int _readMajorVersion() {
    final match = RegExp(
      r'Version (\d+)\.',
    ).firstMatch(Platform.operatingSystemVersion);
    final version = int.tryParse(match?.group(1) ?? '');
    if (version == null) {
      debugPrint(
        '⚠️ [apple_native] Could not read the OS version from '
        '"${Platform.operatingSystemVersion}"; assuming 26.',
      );
    }
    return version ?? 26;
  }

  /// The major iOS version (26, 27, …), or null when not on iOS.
  static int? get iosVersion {
    ensureInitialized();
    return _cachedIOSVersion;
  }

  /// The major macOS version (26, 27, …), or null when not on macOS.
  static int? get macOSVersion {
    ensureInitialized();
    return _cachedMacOSVersion;
  }

  /// Whether the app runs on iOS.
  static bool get isIOS => Platform.isIOS;

  /// Whether the app runs on macOS.
  static bool get isMacOS => Platform.isMacOS;

  /// Pretends the running OS has these major versions, so a test can check a
  /// version gate. [Platform] itself is not changed. Call [reset] afterwards.
  @visibleForTesting
  static void debugOverrideVersions({int? iosVersion, int? macOSVersion}) {
    _cachedIOSVersion = iosVersion;
    _cachedMacOSVersion = macOSVersion;
    _isInitialized = true;
  }

  /// Forgets the cached version, so the next access reads it again.
  @visibleForTesting
  static void reset() {
    _cachedIOSVersion = null;
    _cachedMacOSVersion = null;
    _isInitialized = false;
  }
}
