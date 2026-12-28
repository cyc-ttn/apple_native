import 'dart:io' show Directory, File;

import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import 'catalogue.dart';

/// Starts the demo app.
void main() => runApp(const DemoApp());

/// The root of the demo: a [WidgetsApp] whose home is the [Catalogue].
class DemoApp extends StatefulWidget {
  /// Creates the demo app.
  const DemoApp({super.key});

  /// Creates the app's state.
  @override
  State<DemoApp> createState() => _DemoAppState();
}

/// Holds the navigator observer for the lifetime of the app.
class _DemoAppState extends State<DemoApp> {
  /// Lets native views hide while a sheet, popup or dialog covers them.
  final CNTabBarRouteObserver _observer = CNTabBarRouteObserver();

  /// Builds the route [WidgetsApp] uses for its home page.
  PageRoute<T> _buildRoute<T>(RouteSettings settings, WidgetBuilder builder) {
    return PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, _, _) => builder(context),
    );
  }

  /// The app's navigator, for [_openRequestedDemo].
  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();

  /// Opens the requested demo once the catalogue is on screen.
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(seconds: 1), _openRequestedDemo);
  }

  /// Pushes the demo named in the file `demo` of the app's temporary
  /// directory over the catalogue, so one component can be opened without
  /// tapping through the list. On a simulator:
  ///
  /// ```sh
  /// echo CNButton > "$(xcrun simctl get_app_container booted \
  ///   com.dlab.cupertinoNativeExample data)/tmp/demo"
  /// ```
  ///
  /// Dart sees no environment variables on iOS, so a file carries the name.
  void _openRequestedDemo() {
    final file = File('${Directory.systemTemp.path}/demo');
    if (!mounted || !file.existsSync()) return;
    final name = file.readAsStringSync().trim();
    for (final entry in demoEntries) {
      if (entry.name == name && entry.isSupported) {
        _navigator.currentState?.push(
          _buildRoute<void>(const RouteSettings(), entry.builder),
        );
      }
    }
  }

  /// Builds the widget.
  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      title: 'apple_native',
      color: const Color(0xFF007AFF),
      pageRouteBuilder: _buildRoute,
      navigatorObservers: [_observer],
      navigatorKey: _navigator,
      home: const Catalogue(),
    );
  }
}
