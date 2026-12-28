import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNTabBar]: a default bar and a tinted, split one with badges.
class TabBarDemo extends StatefulWidget {
  /// Creates the demo.
  const TabBarDemo({super.key});

  /// Creates the demo's state.
  @override
  State<TabBarDemo> createState() => _TabBarDemoState();
}

/// Holds the selected tab of each bar.
class _TabBarDemoState extends State<TabBarDemo> {
  /// The selected tab of the default bar.
  int _plain = 0;

  /// The selected tab of the split bar.
  int _split = 0;

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNTabBar',
      children: [
        const DemoLabel('Default'),
        CNTabBar(
          items: const [
            CNTabBarItem(label: 'Home', icon: CNSymbol('house')),
            CNTabBarItem(label: 'Library', icon: CNSymbol('books.vertical')),
            CNTabBarItem(label: 'Profile', icon: CNSymbol('person')),
          ],
          currentIndex: _plain,
          onTap: (index) => setState(() => _plain = index),
        ),
        Text('currentIndex: $_plain'),
        const DemoLabel('Tinted, split, with a count badge and a dot badge'),
        CNTabBar(
          items: const [
            CNTabBarItem(
              label: 'Inbox',
              icon: CNSymbol('tray'),
              activeIcon: CNSymbol('tray.fill'),
              badge: '3',
            ),
            CNTabBarItem(
              label: 'Updates',
              icon: CNSymbol('bell'),
              badge: CNTabBarItem.dotBadge,
            ),
            CNTabBarItem(label: 'New', icon: CNSymbol('plus')),
          ],
          currentIndex: _split,
          tint: demoAccent,
          split: true,
          onTap: (index) => setState(() => _split = index),
        ),
        Text('currentIndex: $_split'),
      ],
    );
  }
}
