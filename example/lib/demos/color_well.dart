import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNColorWell]: a default well and a larger, titled one without
/// an alpha slider.
class ColorWellDemo extends StatefulWidget {
  /// Creates the demo.
  const ColorWellDemo({super.key});

  /// Creates the demo's state.
  @override
  State<ColorWellDemo> createState() => _ColorWellDemoState();
}

/// Holds the colour of each well.
class _ColorWellDemoState extends State<ColorWellDemo> {
  /// The colour of the default well.
  Color _plain = const Color(0xFF007AFF);

  /// The colour of the opaque well.
  Color _opaque = demoAccent;

  /// Formats [color] as `#AARRGGBB`.
  String _hex(Color color) =>
      '#${color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNColorWell',
      children: [
        const DemoLabel('Default'),
        CNColorWell(
          color: _plain,
          onChanged: (color) => setState(() => _plain = color),
        ),
        Text('color: ${_hex(_plain)}'),
        const DemoLabel('Size 44, titled, no alpha'),
        CNColorWell(
          color: _opaque,
          size: 44,
          title: 'Accent Color',
          supportsAlpha: false,
          onChanged: (color) => setState(() => _opaque = color),
        ),
        Text('color: ${_hex(_opaque)}'),
      ],
    );
  }
}
