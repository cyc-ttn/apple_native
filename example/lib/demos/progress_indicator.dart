import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNProgressIndicator]: a bar with a value, a tinted bar, and an
/// indeterminate spinner.
class ProgressIndicatorDemo extends StatefulWidget {
  /// Creates the demo.
  const ProgressIndicatorDemo({super.key});

  /// Creates the demo's state.
  @override
  State<ProgressIndicatorDemo> createState() => _ProgressIndicatorDemoState();
}

/// Holds the progress the bars show.
class _ProgressIndicatorDemoState extends State<ProgressIndicatorDemo> {
  /// The progress, from 0 to 1.
  double _value = 0.25;

  /// Adds a quarter to the progress, starting over after the end.
  void _advance() => setState(() {
    _value = _value >= 1 ? 0 : _value + 0.25;
  });

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNProgressIndicator',
      children: [
        const DemoLabel('Default: a bar with a value'),
        CNProgressIndicator(value: _value),
        const DemoLabel('Tinted bar'),
        CNProgressIndicator(value: _value, tint: demoAccent),
        const DemoLabel('Spinner, no value'),
        const CNProgressIndicator(style: CNProgressStyle.spinner),
        const DemoLabel('Large spinner with a value'),
        CNProgressIndicator(
          value: _value,
          style: CNProgressStyle.spinner,
          size: CNControlSize.large,
        ),
        CNButton(label: 'Advance', onPressed: _advance),
        Text('value: $_value'),
      ],
    );
  }
}
