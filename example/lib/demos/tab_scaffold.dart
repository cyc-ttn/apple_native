import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNTabScaffold], which lays out the whole page: its tabs
/// around a body that is the demo page itself. The default lets the
/// scaffold choose where the tabs go; the body's controls force a
/// placement and a tint.
class TabScaffoldDemo extends StatefulWidget {
  /// Creates the demo.
  const TabScaffoldDemo({super.key});

  /// Creates the demo's state.
  @override
  State<TabScaffoldDemo> createState() => _TabScaffoldDemoState();
}

/// Holds the selected tab and the scaffold's configuration.
class _TabScaffoldDemoState extends State<TabScaffoldDemo> {
  /// The selected tab.
  int _index = 0;

  /// The segment of the placement control: 0 lets the scaffold choose,
  /// the others force `CNTabPlacement.values[_placement - 1]`.
  int _placement = 0;

  /// Whether the tabs are tinted.
  bool _tinted = false;

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return CNFoldableScope(
      child: CNTabScaffold(
        items: const [
          CNTabBarItem(label: 'Home', icon: CNSymbol('house')),
          CNTabBarItem(label: 'Library', icon: CNSymbol('books.vertical')),
          CNTabBarItem(label: 'Profile', icon: CNSymbol('person')),
        ],
        currentIndex: _index,
        onTap: (index) => setState(() => _index = index),
        tint: _tinted ? demoAccent : null,
        backgroundColor: demoBackground(context),
        placement: _placement == 0
            ? null
            : CNTabPlacement.values[_placement - 1],
        body: DemoPage(
          title: 'CNTabScaffold',
          children: [
            Text('currentIndex: $_index'),
            const DemoLabel('Placement: chosen by the scaffold, or forced'),
            CNSegmentedControl(
              labels: const ['Auto', 'Bottom', 'Rail', 'Sidebar'],
              selectedIndex: _placement,
              onValueChanged: (index) => setState(() => _placement = index),
            ),
            const DemoLabel('Tinted'),
            CNSwitch(
              value: _tinted,
              onChanged: (value) => setState(() => _tinted = value),
            ),
          ],
        ),
      ),
    );
  }
}
