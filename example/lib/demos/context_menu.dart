import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNContextMenu]: a default context menu, one that lifts a
/// preview, and one opened from code.
class ContextMenuDemo extends StatefulWidget {
  /// Creates the demo.
  const ContextMenuDemo({super.key});

  /// Creates the demo's state.
  @override
  State<ContextMenuDemo> createState() => _ContextMenuDemoState();
}

/// Holds the last selected path.
class _ContextMenuDemoState extends State<ContextMenuDemo> {
  /// The state of the default menu, to open it from code.
  final GlobalKey<CNContextMenuState> _menuKey = GlobalKey();

  /// The path last selected in either menu.
  List<int>? _path;

  /// The entries both menus show.
  static const List<CNPopupMenuEntry> _items = [
    CNPopupMenuItem(label: 'Copy', icon: CNSymbol('doc.on.doc')),
    CNPopupMenuSubmenu(
      label: 'Share',
      icon: CNSymbol('square.and.arrow.up'),
      items: [
        CNPopupMenuItem(label: 'Messages'),
        CNPopupMenuItem(label: 'Mail'),
      ],
    ),
    CNPopupMenuDivider(),
    CNPopupMenuItem(label: 'Delete', isDestructive: true),
  ];

  /// Builds the box a menu is attached to, showing [text].
  Widget _buildTarget(String text) {
    return Container(
      padding: const EdgeInsets.all(20),
      color: const Color(0x33808080),
      child: Text(text),
    );
  }

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNContextMenu',
      children: [
        const DemoLabel('Default: long press on iOS, secondary click on macOS'),
        CNContextMenu(
          key: _menuKey,
          items: _items,
          onSelected: (path) => setState(() => _path = path),
          child: _buildTarget('Open my context menu'),
        ),
        CNButton(
          label: 'Open it from code',
          onPressed: () => _menuKey.currentState?.showMenu(),
        ),
        const DemoLabel('With a preview (iOS)'),
        CNContextMenu(
          items: _items,
          showsPreview: true,
          previewCornerRadius: 20,
          onSelected: (path) => setState(() => _path = path),
          child: _buildTarget('Open mine with a preview'),
        ),
        Text('onSelected: $_path'),
      ],
    );
  }
}
