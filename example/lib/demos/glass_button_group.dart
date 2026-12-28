import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNGlassButtonGroup]: a default row of buttons and a vertical
/// group whose buttons share one glass shape.
class GlassButtonGroupDemo extends StatefulWidget {
  /// Creates the demo.
  const GlassButtonGroupDemo({super.key});

  /// Creates the demo's state.
  @override
  State<GlassButtonGroupDemo> createState() => _GlassButtonGroupDemoState();
}

/// Holds the name of the last button pressed.
class _GlassButtonGroupDemoState extends State<GlassButtonGroupDemo> {
  /// The last button pressed.
  String _last = 'nothing pressed';

  /// Records a press of the button called [name].
  void _press(String name) => setState(() => _last = '$name pressed');

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNGlassButtonGroup',
      children: [
        const DemoLabel('Default'),
        CNGlassButtonGroup(
          buttons: [
            CNButtonData.icon(
              icon: const CNSymbol('house'),
              onPressed: () => _press('Home'),
            ),
            CNButtonData.icon(
              icon: const CNSymbol('gear'),
              onPressed: () => _press('Settings'),
            ),
            CNButtonData(label: 'More', onPressed: () => _press('More')),
          ],
        ),
        const DemoLabel('Vertical, tinted, one shared glass shape'),
        CNGlassButtonGroup(
          axis: Axis.vertical,
          spacing: 0,
          buttons: [
            CNButtonData.icon(
              icon: const CNSymbol('plus'),
              tint: demoAccent,
              config: const CNButtonDataConfig(glassEffectUnionId: 'zoom'),
              onPressed: () => _press('Zoom in'),
            ),
            CNButtonData.icon(
              icon: const CNSymbol('minus'),
              tint: demoAccent,
              config: const CNButtonDataConfig(glassEffectUnionId: 'zoom'),
              onPressed: () => _press('Zoom out'),
            ),
          ],
        ),
        Text(_last),
      ],
    );
  }
}
