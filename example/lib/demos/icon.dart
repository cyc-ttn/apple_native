import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNIcon]: a default symbol, a coloured one, and one that plays
/// an effect each time a counter changes.
class IconDemo extends StatefulWidget {
  /// Creates the demo.
  const IconDemo({super.key});

  /// Creates the demo's state.
  @override
  State<IconDemo> createState() => _IconDemoState();
}

/// Holds the counter that triggers the icon's effect.
class _IconDemoState extends State<IconDemo> {
  /// The effect trigger: the icon bounces each time it changes.
  int _trigger = 0;

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNIcon',
      children: [
        const DemoLabel('Default'),
        const CNIcon(symbol: CNSymbol('heart')),
        const DemoLabel('Size 40, coloured, hierarchical'),
        const CNIcon(
          symbol: CNSymbol('cloud.sun.rain.fill'),
          size: 40,
          color: demoAccent,
          mode: CNSymbolRenderingMode.hierarchical,
        ),
        const DemoLabel('Pulses continuously'),
        const CNIcon(
          symbol: CNSymbol('dot.radiowaves.left.and.right'),
          size: 32,
          effect: CNSymbolEffect.pulse(),
        ),
        const DemoLabel('Bounces when the trigger changes'),
        CNIcon(
          symbol: const CNSymbol('bell.fill'),
          size: 32,
          triggeredEffect: const CNSymbolEffect.bounce(),
          effectTrigger: _trigger,
        ),
        CNButton(
          label: 'Change trigger',
          onPressed: () => setState(() => _trigger++),
        ),
        Text('effectTrigger: $_trigger'),
      ],
    );
  }
}
