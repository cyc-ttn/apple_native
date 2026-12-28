import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNPopupMenuButton]: a default text button and an icon button
/// whose menu has a submenu.
class PopupMenuButtonDemo extends StatefulWidget {
  /// Creates the demo.
  const PopupMenuButtonDemo({super.key});

  /// Creates the demo's state.
  @override
  State<PopupMenuButtonDemo> createState() => _PopupMenuButtonDemoState();
}

/// Holds the last selection of each menu.
class _PopupMenuButtonDemoState extends State<PopupMenuButtonDemo> {
  /// The index selected in the default button's menu.
  int? _index;

  /// The path selected in the icon button's menu.
  List<int>? _path;

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNPopupMenuButton',
      children: [
        const DemoLabel('Default'),
        CNPopupMenuButton(
          buttonLabel: 'Actions',
          items: const [
            CNPopupMenuItem(label: 'Copy', icon: CNSymbol('doc.on.doc')),
            CNPopupMenuItem(label: 'Share'),
            CNPopupMenuDivider(),
            CNPopupMenuItem(label: 'Delete', isDestructive: true),
          ],
          onSelected: (index) => setState(() => _index = index),
        ),
        Text('onSelected: $_index'),
        const DemoLabel('Icon button, with a submenu'),
        CNPopupMenuButton.icon(
          buttonIcon: const CNSymbol('ellipsis'),
          items: const [
            CNPopupMenuItem(label: 'Rename'),
            CNPopupMenuSubmenu(
              label: 'Sort by',
              items: [
                CNPopupMenuItem(label: 'Name', checked: true),
                CNPopupMenuItem(label: 'Date'),
              ],
            ),
          ],
          onPathSelected: (path) => setState(() => _path = path),
        ),
        Text('onPathSelected: $_path'),
      ],
    );
  }
}
