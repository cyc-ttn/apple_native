import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNGauge]: a default capacity gauge, a circular one with
/// labels, and an editable rating.
class GaugeDemo extends StatefulWidget {
  /// Creates the demo.
  const GaugeDemo({super.key});

  /// Creates the demo's state.
  @override
  State<GaugeDemo> createState() => _GaugeDemoState();
}

/// Holds the rating and the level the gauges show.
class _GaugeDemoState extends State<GaugeDemo> {
  /// The level of the capacity and circular gauges, from 0 to 1.
  double _level = 0.4;

  /// The rating the user set, from 0 to 5.
  double _rating = 3;

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNGauge',
      children: [
        const DemoLabel('Default: capacity'),
        CNGauge(value: _level),
        const DemoLabel('Circular, tinted, with labels'),
        CNGauge(
          value: _level,
          style: CNGaugeStyle.circular,
          tint: demoAccent,
          label: 'Disk',
          currentValueLabel: '${(_level * 100).round()}',
          minimumValueLabel: '0',
          maximumValueLabel: '100',
        ),
        CNSlider(
          value: _level,
          onChanged: (value) => setState(() => _level = value),
        ),
        Text('value: ${_level.toStringAsFixed(2)}'),
        const DemoLabel('Rating, editable'),
        CNGauge(
          value: _rating,
          max: 5,
          style: CNGaugeStyle.rating,
          onChanged: (value) => setState(() => _rating = value),
        ),
        Text('rating: ${_rating.round()}'),
      ],
    );
  }
}
