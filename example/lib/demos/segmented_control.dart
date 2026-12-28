import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNSegmentedControl]: a default control with labels and a
/// coloured one with symbols that takes its natural width.
class SegmentedControlDemo extends StatefulWidget {
  /// Creates the demo.
  const SegmentedControlDemo({super.key});

  /// Creates the demo's state.
  @override
  State<SegmentedControlDemo> createState() => _SegmentedControlDemoState();
}

/// Holds the selected segment of each control.
class _SegmentedControlDemoState extends State<SegmentedControlDemo> {
  /// The selected segment of the default control.
  int _plain = 0;

  /// The selected segment of the symbol control.
  int _symbols = 1;

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNSegmentedControl',
      children: [
        const DemoLabel('Default'),
        CNSegmentedControl(
          labels: const ['Day', 'Week', 'Month'],
          selectedIndex: _plain,
          onValueChanged: (index) => setState(() => _plain = index),
        ),
        Text('selectedIndex: $_plain'),
        const DemoLabel('Symbols, coloured, shrink-wrapped'),
        CNSegmentedControl(
          labels: const ['List', 'Grid'],
          sfSymbols: const [
            CNSymbol('list.bullet'),
            CNSymbol('square.grid.2x2'),
          ],
          color: demoAccent,
          shrinkWrap: true,
          selectedIndex: _symbols,
          onValueChanged: (index) => setState(() => _symbols = index),
        ),
        Text('selectedIndex: $_symbols'),
      ],
    );
  }
}
