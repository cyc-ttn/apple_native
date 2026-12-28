import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNTabBarNative], which takes over the screen on iOS (its
/// close button comes back here) and becomes the window's sidebar on
/// macOS (the Disable button removes it).
class NativeTabBarDemo extends StatefulWidget {
  /// Creates the demo.
  const NativeTabBarDemo({super.key});

  /// Creates the demo's state.
  @override
  State<NativeTabBarDemo> createState() => _NativeTabBarDemoState();
}

/// Holds the last event the native tab bar reported.
class _NativeTabBarDemoState extends State<NativeTabBarDemo> {
  /// The last event the native tab bar reported.
  String _event = 'not enabled yet';

  /// The rows of the Feed tab's native list.
  static const List<CNListItem> _feed = [
    CNListItem(title: 'First post', subtitle: 'Today'),
    CNListItem(title: 'Second post', subtitle: 'Yesterday', showChevron: true),
    CNListItem(title: 'Third post', trailingText: '3'),
  ];

  /// Whether the system is in dark mode; the bar is light on iOS unless
  /// it is told otherwise.
  bool get _isDark =>
      MediaQuery.platformBrightnessOf(context) == Brightness.dark;

  /// Records [event] as the last one.
  void _report(String event) {
    if (mounted) setState(() => _event = event);
  }

  /// Presents the default tab bar: two plain tabs.
  Future<void> _enablePlain() async {
    await CNTabBarNative.enable(
      tabs: const [
        CNTab(title: 'Home', sfSymbol: CNSymbol('house')),
        CNTab(title: 'Profile', sfSymbol: CNSymbol('person')),
      ],
      isDark: _isDark,
      onTabSelected: (index) => _report('tab $index selected'),
      onDismissed: () => _report('dismissed'),
    );
    _report('enabled: ${CNTabBarNative.isEnabled}');
  }

  /// Presents the configured tab bar: a native list, a badge, a search
  /// tab, a tint and a bottom accessory.
  Future<void> _enableConfigured() async {
    await CNTabBarNative.enable(
      tabs: const [
        CNTab(
          title: 'Feed',
          sfSymbol: CNSymbol('list.bullet'),
          badgeCount: 3,
          nativeList: CNNativeList(items: _feed),
        ),
        CNTab(title: 'Profile', sfSymbol: CNSymbol('person')),
        CNTab(title: 'Search', isSearchTab: true),
      ],
      tintColor: demoAccent,
      isDark: _isDark,
      minimizeBehavior: CNTabMinimizeBehavior.onScrollDown,
      bottomAccessory: const CNTabAccessory(
        text: 'Now playing',
        sfSymbol: CNSymbol('music.note'),
      ),
      onTabSelected: (index) => _report('tab $index selected'),
      onListItemTap: (tab, item) => _report('row $item of tab $tab tapped'),
      onSearchChanged: (query) => _report('search "$query"'),
      onAccessoryTap: () => _report('accessory tapped'),
      onDismissed: () => _report('dismissed'),
    );
    _report('enabled: ${CNTabBarNative.isEnabled}');
  }

  /// Removes the native tab bar and records it.
  Future<void> _disable() async {
    await CNTabBarNative.disable();
    _report('disabled');
  }

  /// Removes the native tab bar, which outlives the page otherwise.
  @override
  void dispose() {
    CNTabBarNative.disable();
    super.dispose();
  }

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNTabBarNative',
      children: [
        const DemoLabel('Default: two tabs'),
        CNButton(label: 'Enable', onPressed: _enablePlain),
        const DemoLabel('Native list, badge, search tab, tint, accessory'),
        CNButton(label: 'Enable configured', onPressed: _enableConfigured),
        const DemoLabel('Needed on macOS, where the page stays in view'),
        CNButton(label: 'Disable', onPressed: _disable),
        Text(_event),
      ],
    );
  }
}
