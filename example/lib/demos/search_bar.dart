import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNSearchBar]: a default expandable bar and an always-open
/// tinted one driven through a controller.
class SearchBarDemo extends StatefulWidget {
  /// Creates the demo.
  const SearchBarDemo({super.key});

  /// Creates the demo's state.
  @override
  State<SearchBarDemo> createState() => _SearchBarDemoState();
}

/// Holds what the bars last reported.
class _SearchBarDemoState extends State<SearchBarDemo> {
  /// Drives the always-open bar from the buttons.
  final CNSearchBarController _controller = CNSearchBarController();

  /// The text the bars last reported.
  String _text = '';

  /// The text last submitted.
  String _submitted = '';

  /// Whether the expandable bar is open.
  bool _expanded = false;

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNSearchBar',
      children: [
        const DemoLabel('Default: expandable'),
        CNSearchBar(
          onChanged: (text) => setState(() => _text = text),
          onSubmitted: (text) => setState(() => _submitted = text),
          onExpandStateChanged: (expanded) =>
              setState(() => _expanded = expanded),
        ),
        Text('expanded: $_expanded'),
        const DemoLabel('Always open, tinted, with a controller'),
        CNSearchBar(
          placeholder: 'Search fruit',
          expandable: false,
          tint: demoAccent,
          controller: _controller,
          onChanged: (text) => setState(() => _text = text),
          onSubmitted: (text) => setState(() => _submitted = text),
        ),
        CNButton(
          label: 'Set text to "apple"',
          onPressed: () => _controller.setText('apple'),
        ),
        CNButton(label: 'Clear', onPressed: () => _controller.clear()),
        Text('onChanged: "$_text"'),
        Text('onSubmitted: "$_submitted"'),
      ],
    );
  }
}
