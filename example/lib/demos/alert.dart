import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNAlert]: a default two-button alert and one with a text
/// field and a default action.
class AlertDemo extends StatefulWidget {
  /// Creates the demo.
  const AlertDemo({super.key});

  /// Creates the demo's state.
  @override
  State<AlertDemo> createState() => _AlertDemoState();
}

/// Holds the result of the last alert.
class _AlertDemoState extends State<AlertDemo> {
  /// What the last alert returned.
  String _result = 'no alert shown yet';

  /// Shows the default alert and records the chosen action.
  Future<void> _showBasic() async {
    final result = await CNAlert.show<String>(
      context: context,
      title: 'Delete photo?',
      message: 'This cannot be undone.',
      actions: const [
        CNAlertAction(label: 'Cancel', isCancel: true),
        CNAlertAction(label: 'Delete', value: 'delete', isDestructive: true),
      ],
    );
    if (!mounted) return;
    setState(() => _result = 'value: ${result?.value}');
  }

  /// Shows the alert with a text field and records the action and text.
  Future<void> _showTextField() async {
    final result = await CNAlert.show<String>(
      context: context,
      title: 'Rename',
      textFields: const [
        CNAlertTextField(placeholder: 'Name', initialText: 'Untitled'),
      ],
      actions: const [
        CNAlertAction(label: 'Cancel', isCancel: true),
        CNAlertAction(label: 'Save', value: 'save', isDefault: true),
      ],
    );
    if (!mounted) return;
    setState(() {
      _result = 'value: ${result?.value}, textFields: ${result?.textFields}';
    });
  }

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNAlert',
      children: [
        const DemoLabel('Default'),
        CNButton(label: 'Show alert', onPressed: _showBasic),
        const DemoLabel('With a text field and a default action'),
        CNButton(label: 'Show rename alert', onPressed: _showTextField),
        Text(_result),
      ],
    );
  }
}
