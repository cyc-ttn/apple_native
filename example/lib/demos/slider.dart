import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNSlider]: a default slider and a coloured one that steps by
/// ten and shows tick marks.
class SliderDemo extends StatefulWidget {
  /// Creates the demo.
  const SliderDemo({super.key});

  /// Creates the demo's state.
  @override
  State<SliderDemo> createState() => _SliderDemoState();
}

/// Holds the values of the two sliders.
class _SliderDemoState extends State<SliderDemo> {
  /// The value of the default slider, from 0 to 1.
  double _plain = 0.5;

  /// The value of the stepped slider, from 0 to 100.
  double _stepped = 30;

  /// Whether the stepped slider is being dragged.
  bool _dragging = false;

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNSlider',
      children: [
        const DemoLabel('Default'),
        CNSlider(
          value: _plain,
          onChanged: (value) => setState(() => _plain = value),
        ),
        Text('value: ${_plain.toStringAsFixed(2)}'),
        const DemoLabel('0 to 100 in steps of 10, coloured, with ticks'),
        CNSlider(
          value: _stepped,
          max: 100,
          step: 10,
          numberOfTicks: 11,
          color: demoAccent,
          onChanged: (value) => setState(() => _stepped = value),
          onChangeStart: (_) => setState(() => _dragging = true),
          onChangeEnd: (_) => setState(() => _dragging = false),
        ),
        Text('value: ${_stepped.round()}, dragging: $_dragging'),
      ],
    );
  }
}
