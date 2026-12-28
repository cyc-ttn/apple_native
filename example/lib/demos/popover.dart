import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNPopover]: a default popover with a title and a button, and
/// a tinted one with rows, a switch and a gauge.
class PopoverDemo extends StatefulWidget {
  /// Creates the demo.
  const PopoverDemo({super.key});

  /// Creates the demo's state.
  @override
  State<PopoverDemo> createState() => _PopoverDemoState();
}

/// Holds what the popovers reported.
class _PopoverDemoState extends State<PopoverDemo> {
  /// Anchors the default popover.
  final GlobalKey _plainKey = GlobalKey();

  /// Anchors the configured popover.
  final GlobalKey _sortKey = GlobalKey();

  /// The id the last popover returned.
  String? _returned;

  /// The sort order picked in the configured popover.
  String _sort = 'name';

  /// The value of the configured popover's switch.
  bool _foldersOnTop = false;

  /// Shows the default popover.
  Future<void> _showPlain() async {
    final id = await CNPopover.show(
      context: context,
      anchorKey: _plainKey,
      content: const CNPopoverContent(
        title: 'Empty the bin?',
        message: 'The items in it are deleted.',
        actions: [
          CNPopoverAction.cancel(label: 'Cancel'),
          CNPopoverAction(id: 'empty', label: 'Empty'),
        ],
      ),
    );
    if (!mounted) return;
    setState(() => _returned = id);
  }

  /// Shows the popover with rows, a switch and a gauge.
  Future<void> _showSort() async {
    final id = await CNPopover.show(
      context: context,
      anchorKey: _sortKey,
      preferredEdge: CNPopoverEdge.top,
      tint: demoAccent,
      content: CNPopoverContent(
        title: 'Sort by',
        gauges: const [CNPopoverGauge(label: 'Storage', value: 0.7)],
        rows: [
          for (final (id, label) in [('name', 'Name'), ('date', 'Date')])
            CNPopoverRow(
              id: id,
              item: CNListItem(title: label),
              checked: id == _sort,
            ),
        ],
        toggles: [
          CNPopoverToggle(
            id: 'folders',
            label: 'Folders on top',
            value: _foldersOnTop,
          ),
        ],
      ),
      onToggleChanged: (id, value) => setState(() => _foldersOnTop = value),
    );
    if (!mounted) return;
    setState(() {
      _returned = id;
      if (id != null) _sort = id;
    });
  }

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNPopover',
      children: [
        const DemoLabel('Default: a title, a message and buttons'),
        CNButton(key: _plainKey, label: 'Show popover', onPressed: _showPlain),
        const DemoLabel('Tinted, above the anchor: rows, a switch, a gauge'),
        CNButton(key: _sortKey, label: 'Sort', onPressed: _showSort),
        Text('returned: $_returned'),
        Text('sort: $_sort, folders on top: $_foldersOnTop'),
      ],
    );
  }
}
