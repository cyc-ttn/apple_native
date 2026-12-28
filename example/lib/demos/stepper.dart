import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNStepper]: a default stepper and a coloured one that wraps
/// around a short range.
class StepperDemo extends StatefulWidget {
  /// Creates the demo.
  const StepperDemo({super.key});

  /// Creates the demo's state.
  @override
  State<StepperDemo> createState() => _StepperDemoState();
}

/// Holds the values of the two steppers.
class _StepperDemoState extends State<StepperDemo> {
  /// The value of the default stepper, from 0 to 100.
  double _plain = 0;

  /// The value of the wrapping stepper, from 1 to 5.
  double _wrapping = 1;

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNStepper',
      children: [
        const DemoLabel('Default'),
        CNStepper(
          value: _plain,
          onChanged: (value) => setState(() => _plain = value),
        ),
        Text('value: ${_plain.round()}'),
        const DemoLabel('1 to 5 in halves, wraps, coloured'),
        CNStepper(
          value: _wrapping,
          min: 1,
          max: 5,
          step: 0.5,
          wraps: true,
          color: demoAccent,
          onChanged: (value) => setState(() => _wrapping = value),
        ),
        Text('value: $_wrapping'),
      ],
    );
  }
}
