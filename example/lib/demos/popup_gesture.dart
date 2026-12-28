import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNPopupGesture]: a default long-press menu and one with a
/// tinted backdrop and no haptic feedback.
class PopupGestureDemo extends StatefulWidget {
  /// Creates the demo.
  const PopupGestureDemo({super.key});

  /// Creates the demo's state.
  @override
  State<PopupGestureDemo> createState() => _PopupGestureDemoState();
}

/// Holds the last selected index.
class _PopupGestureDemoState extends State<PopupGestureDemo> {
  /// The index last selected in either menu.
  int? _index;

  /// The entries both menus show.
  static const List<CNPopupMenuEntry> _items = [
    CNPopupMenuItem(label: 'Copy', icon: CNSymbol('doc.on.doc')),
    CNPopupMenuItem(label: 'Share', icon: CNSymbol('square.and.arrow.up')),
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
      title: 'CNPopupGesture',
      children: [
        const DemoLabel('Default: long press (or secondary click on macOS)'),
        CNPopupGesture(
          items: _items,
          onSelected: (index) => setState(() => _index = index),
          child: _buildTarget('Long press me'),
        ),
        const DemoLabel('Tinted backdrop, no haptic feedback'),
        CNPopupGesture(
          items: _items,
          overlayColor: const Color(0x66FF9500),
          enableHapticFeedback: false,
          onSelected: (index) => setState(() => _index = index),
          child: _buildTarget('Long press me too'),
        ),
        Text('onSelected: $_index'),
      ],
    );
  }
}
