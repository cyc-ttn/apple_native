import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNSwitch]: a default switch and a coloured one.
class SwitchDemo extends StatefulWidget {
  /// Creates the demo.
  const SwitchDemo({super.key});

  /// Creates the demo's state.
  @override
  State<SwitchDemo> createState() => _SwitchDemoState();
}

/// Holds the values of the two switches.
class _SwitchDemoState extends State<SwitchDemo> {
  /// The value of the default switch.
  bool _plain = false;

  /// The value of the coloured switch.
  bool _coloured = true;

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNSwitch',
      children: [
        const DemoLabel('Default'),
        CNSwitch(
          value: _plain,
          onChanged: (value) => setState(() => _plain = value),
        ),
        Text('value: $_plain'),
        const DemoLabel('Coloured'),
        CNSwitch(
          value: _coloured,
          color: demoAccent,
          onChanged: (value) => setState(() => _coloured = value),
        ),
        Text('value: $_coloured'),
        const DemoLabel('Disabled'),
        CNSwitch(value: true, enabled: false, onChanged: (_) {}),
      ],
    );
  }
}
