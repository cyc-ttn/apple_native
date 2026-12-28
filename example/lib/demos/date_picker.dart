import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNDatePicker]: a default date picker and a tinted inline one
/// for a date and time.
class DatePickerDemo extends StatefulWidget {
  /// Creates the demo.
  const DatePickerDemo({super.key});

  /// Creates the demo's state.
  @override
  State<DatePickerDemo> createState() => _DatePickerDemoState();
}

/// Holds the value of each picker.
class _DatePickerDemoState extends State<DatePickerDemo> {
  /// The value of the default picker.
  DateTime _date = DateTime(2026, 11, 3);

  /// The value of the inline picker.
  DateTime _dateAndTime = DateTime(2026, 11, 3, 9, 30);

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNDatePicker',
      children: [
        const DemoLabel('Default'),
        CNDatePicker(
          value: _date,
          onChanged: (value) => setState(() => _date = value),
        ),
        Text('value: $_date'),
        const DemoLabel('Date and time, inline, tinted, 15 minute steps'),
        CNDatePicker(
          value: _dateAndTime,
          mode: CNDatePickerMode.dateAndTime,
          style: CNDatePickerStyle.inline,
          minuteInterval: 15,
          tint: demoAccent,
          onChanged: (value) => setState(() => _dateAndTime = value),
        ),
        Text('value: $_dateAndTime'),
      ],
    );
  }
}
