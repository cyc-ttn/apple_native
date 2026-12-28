import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNSidebar]: a default sidebar with sections and a tinted,
/// icons-only one beside it.
class SidebarDemo extends StatefulWidget {
  /// Creates the demo.
  const SidebarDemo({super.key});

  /// Creates the demo's state.
  @override
  State<SidebarDemo> createState() => _SidebarDemoState();
}

/// Holds the selected row, shared by both sidebars.
class _SidebarDemoState extends State<SidebarDemo> {
  /// The selected row, counted across the sections.
  int _selected = 0;

  /// The sections both sidebars show.
  static const List<CNSidebarSection> _sections = [
    CNSidebarSection(
      items: [
        CNSidebarItem(title: 'Inbox', sfSymbol: CNSymbol('tray'), badge: '3'),
        CNSidebarItem(title: 'Sent', sfSymbol: CNSymbol('paperplane')),
      ],
    ),
    CNSidebarSection(
      title: 'Smart Mailboxes',
      items: [CNSidebarItem(title: 'Today', sfSymbol: CNSymbol('calendar'))],
    ),
  ];

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNSidebar',
      children: [
        const DemoLabel('Default, and tinted with icons only'),
        SizedBox(
          height: 260,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: CNSidebar.width,
                child: CNSidebar(
                  sections: _sections,
                  selectedIndex: _selected,
                  onSelected: (index) => setState(() => _selected = index),
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: CNTabRail.railWidth,
                child: CNSidebar(
                  sections: _sections,
                  selectedIndex: _selected,
                  tint: demoAccent,
                  iconsOnly: true,
                  onSelected: (index) => setState(() => _selected = index),
                ),
              ),
            ],
          ),
        ),
        Text('selectedIndex: $_selected'),
      ],
    );
  }
}
