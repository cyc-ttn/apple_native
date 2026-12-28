import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNActionSheet]: a default centred sheet and one anchored to
/// the button that opens it.
class ActionSheetDemo extends StatefulWidget {
  /// Creates the demo.
  const ActionSheetDemo({super.key});

  /// Creates the demo's state.
  @override
  State<ActionSheetDemo> createState() => _ActionSheetDemoState();
}

/// Holds the choice made in the last sheet.
class _ActionSheetDemoState extends State<ActionSheetDemo> {
  /// Finds the button the anchored sheet opens from.
  final GlobalKey _anchorKey = GlobalKey();

  /// What the last sheet returned.
  String _result = 'no sheet shown yet';

  /// The actions both sheets show.
  static const List<CNActionSheetAction<String>> _actions = [
    CNActionSheetAction(label: 'Duplicate', value: 'duplicate'),
    CNActionSheetAction(label: 'Delete', value: 'delete', isDestructive: true),
  ];

  /// Shows a sheet at [anchorRect], or centred without one, and records
  /// the choice.
  Future<void> _show({Rect? anchorRect}) async {
    final choice = await CNActionSheet.show<String>(
      context: context,
      title: 'Photo',
      message: 'Choose what to do with it.',
      actions: _actions,
      cancelLabel: 'Cancel',
      anchorRect: anchorRect,
    );
    if (!mounted) return;
    setState(() => _result = 'returned: $choice');
  }

  /// Shows the sheet anchored to the second button.
  Future<void> _showAnchored() {
    final box = _anchorKey.currentContext!.findRenderObject()! as RenderBox;
    return _show(anchorRect: box.localToGlobal(Offset.zero) & box.size);
  }

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNActionSheet',
      children: [
        const DemoLabel('Default: no anchor'),
        CNButton(label: 'Show action sheet', onPressed: _show),
        const DemoLabel('Anchored to its button (a menu on macOS)'),
        CNButton(
          key: _anchorKey,
          label: 'Show anchored',
          onPressed: _showAnchored,
        ),
        Text(_result),
      ],
    );
  }
}
