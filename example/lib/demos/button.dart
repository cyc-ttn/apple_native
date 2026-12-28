import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNButton]: a default button, a tinted one with an icon, and an
/// icon-only one.
class ButtonDemo extends StatefulWidget {
  /// Creates the demo.
  const ButtonDemo({super.key});

  /// Creates the demo's state.
  @override
  State<ButtonDemo> createState() => _ButtonDemoState();
}

/// Counts the presses of the buttons.
class _ButtonDemoState extends State<ButtonDemo> {
  /// What the last press was, shown under the buttons.
  String _last = 'nothing pressed';

  /// How many presses there have been.
  int _count = 0;

  /// Records a press of the button called [name].
  void _press(String name) => setState(() {
    _count++;
    _last = '$name pressed ($_count)';
  });

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNButton',
      children: [
        const DemoLabel('Default'),
        CNButton(label: 'Default', onPressed: () => _press('Default')),
        const DemoLabel('Tinted, prominent glass, with an icon'),
        CNButton(
          label: 'Tinted',
          icon: const CNSymbol('star.fill'),
          tint: demoAccent,
          config: const CNButtonConfig(style: CNButtonStyle.prominentGlass),
          onPressed: () => _press('Tinted'),
        ),
        const DemoLabel('Glass with a tint: it colours the label, not the icon'),
        CNButton(
          label: 'Glass',
          icon: const CNSymbol('star.fill'),
          tint: demoAccent,
          onPressed: () => _press('Glass'),
        ),
        CNButton.icon(
          icon: const CNSymbol('ellipsis'),
          tint: demoAccent,
          onPressed: () => _press('Glass icon'),
        ),
        const DemoLabel('Icon only, with a badge'),
        CNButton.icon(
          icon: const CNSymbol('bell'),
          badgeCount: 3,
          onPressed: () => _press('Icon'),
        ),
        const DemoLabel('Every style, with no tint'),
        for (final style in CNButtonStyle.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: CNButton(
              label: style.name,
              config: CNButtonConfig(style: style),
              onPressed: () => _press(style.name),
            ),
          ),
        const DemoLabel('Disabled'),
        const CNButton(label: 'Disabled', enabled: false),
        Text(_last),
      ],
    );
  }
}
