import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNTabRail]: the default icon rail and a tinted rail in the
/// sidebar style.
class TabRailDemo extends StatefulWidget {
  /// Creates the demo.
  const TabRailDemo({super.key});

  /// Creates the demo's state.
  @override
  State<TabRailDemo> createState() => _TabRailDemoState();
}

/// Holds the selected tab of each rail.
class _TabRailDemoState extends State<TabRailDemo> {
  /// The selected tab of the default rail.
  int _rail = 0;

  /// The selected tab of the sidebar-style rail.
  int _sidebar = 1;

  /// The tabs both rails show.
  static const List<CNTabBarItem> _items = [
    CNTabBarItem(label: 'Home', icon: CNSymbol('house')),
    CNTabBarItem(label: 'Library', icon: CNSymbol('books.vertical')),
    CNTabBarItem(label: 'Profile', icon: CNSymbol('person'), badge: '2'),
  ];

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNTabRail',
      children: [
        const DemoLabel('Default: the rail style'),
        CNTabRail(
          items: _items,
          currentIndex: _rail,
          onTap: (index) => setState(() => _rail = index),
        ),
        Text('currentIndex: $_rail'),
        const DemoLabel('Sidebar style, tinted'),
        SizedBox(
          height: 200,
          child: CNTabRail(
            items: _items,
            currentIndex: _sidebar,
            style: CNTabRailStyle.sidebar,
            tint: demoAccent,
            onTap: (index) => setState(() => _sidebar = index),
          ),
        ),
        Text('currentIndex: $_sidebar'),
      ],
    );
  }
}
