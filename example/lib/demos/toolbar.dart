import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNToolbar]: the window toolbar on macOS, a bottom-style
/// toolbar drawn in place on iOS. A switch turns the default toolbar into
/// a configured one, as only one toolbar can own a Mac window.
class ToolbarDemo extends StatefulWidget {
  /// Creates the demo.
  const ToolbarDemo({super.key});

  /// Creates the demo's state.
  @override
  State<ToolbarDemo> createState() => _ToolbarDemoState();
}

/// Holds the toolbar's configuration and what its items reported.
class _ToolbarDemoState extends State<ToolbarDemo> {
  /// Whether the configured variant is shown.
  bool _configured = false;

  /// The selected segment of the view-mode group.
  int _mode = 0;

  /// What the last toolbar item reported.
  String _last = 'nothing pressed';

  /// Records [event] as the last one.
  void _report(String event) => setState(() => _last = event);

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNToolbar',
      children: [
        const DemoLabel('On macOS the toolbar is at the top of the window.'),
        CNToolbar(
          title: 'Inbox',
          subtitle: _configured ? '3 unread' : null,
          style: _configured ? CNToolbarStyle.expanded : CNToolbarStyle.unified,
          tint: _configured ? demoAccent : null,
          items: [
            CNToolbarButton(
              id: 'compose',
              label: 'New Message',
              icon: const CNSymbol('square.and.pencil'),
              style: _configured
                  ? CNToolbarItemStyle.prominent
                  : CNToolbarItemStyle.plain,
              badge: _configured ? const CNToolbarBadge.count(3) : null,
              onPressed: () => _report('New Message pressed'),
            ),
            const CNToolbarSpace.flexible(id: 'space'),
            CNToolbarSegmentedGroup(
              id: 'mode',
              label: 'View',
              segments: const [
                CNToolbarSegment(label: 'List', icon: CNSymbol('list.bullet')),
                CNToolbarSegment(
                  label: 'Grid',
                  icon: CNSymbol('square.grid.2x2'),
                ),
              ],
              selectedIndices: {_mode},
              onSelected: (index) => setState(() {
                _mode = index;
                _last = 'segment $index selected';
              }),
            ),
            if (_configured)
              CNToolbarMenu(
                id: 'more',
                label: 'More',
                icon: const CNSymbol('ellipsis.circle'),
                items: const [
                  CNPopupMenuItem(label: 'Archive'),
                  CNPopupMenuItem(label: 'Delete', isDestructive: true),
                ],
                onSelected: (path) => _report('menu path $path'),
              ),
            if (_configured)
              CNToolbarSearch(
                id: 'search',
                onChanged: (text) => _report('search "$text"'),
              ),
          ],
        ),
        const DemoLabel('Configured: expanded, tinted, badge, menu, search'),
        CNSwitch(
          value: _configured,
          onChanged: (value) => setState(() => _configured = value),
        ),
        Text('selected segment: $_mode'),
        Text(_last),
      ],
    );
  }
}
