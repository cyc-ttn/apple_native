import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNNativeSheet]: a default one-page sheet and a tinted
/// two-page one with buttons and its own detents.
class NativeSheetDemo extends StatefulWidget {
  /// Creates the demo.
  const NativeSheetDemo({super.key});

  /// Creates the demo's state.
  @override
  State<NativeSheetDemo> createState() => _NativeSheetDemoState();
}

/// Holds the last event a sheet reported.
class _NativeSheetDemoState extends State<NativeSheetDemo> {
  /// The last event a sheet reported.
  String _event = 'no sheet shown yet';

  /// The rows of every page.
  static const List<CNListItem> _people = [
    CNListItem(title: 'Ada', subtitle: 'London', trailingText: '2 km'),
    CNListItem(title: 'Grace', subtitle: 'New York', showChevron: true),
  ];

  /// Records [event] as the last one.
  void _report(String event) {
    if (mounted) setState(() => _event = event);
  }

  /// Shows the default sheet: one page, the default detents.
  Future<void> _showPlain() async {
    final shown = await CNNativeSheet.show(
      pages: const [CNSheetPage(title: 'People', items: _people)],
      onItemTap: (page, index) => _report('item $index of page $page'),
      onDismissed: () => _report('dismissed'),
    );
    _report('show returned $shown');
  }

  /// Shows the two-page sheet with buttons, a tint and three detents.
  Future<void> _showPages() async {
    final shown = await CNNativeSheet.show(
      pages: const [
        CNSheetPage(
          title: 'People',
          sfSymbol: CNSymbol('person.2.fill'),
          buttons: [
            CNSheetButton(id: 'add', sfSymbol: CNSymbol('plus'), label: 'Add'),
          ],
          items: _people,
        ),
        CNSheetPage(title: 'Devices', sfSymbol: CNSymbol('macbook.and.iphone')),
      ],
      detents: const [
        CNSheetDetent.collapsed,
        CNSheetDetent.medium,
        CNSheetDetent.large,
      ],
      initialDetent: CNSheetDetent.medium,
      undimmedDetent: CNSheetDetent.medium,
      tintColor: demoAccent,
      onDetentChanged: (detent) => _report('detent changed'),
      onPageSelected: (page) => _report('page $page selected'),
      onItemTap: (page, index) => _report('item $index of page $page'),
      onButtonTap: (page, id) => _report('button $id of page $page'),
      onDismissed: () => _report('dismissed'),
    );
    _report('show returned $shown');
  }

  /// Dismisses a sheet left open when the page is popped.
  @override
  void dispose() {
    CNNativeSheet.dismiss();
    super.dispose();
  }

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNNativeSheet',
      children: [
        const DemoLabel('Default: one page (the inspector on macOS)'),
        CNButton(label: 'Show sheet', onPressed: _showPlain),
        const DemoLabel('Two pages, buttons, tinted, three detents'),
        CNButton(label: 'Show two pages', onPressed: _showPages),
        CNButton(label: 'Dismiss', onPressed: CNNativeSheet.dismiss),
        Text(_event),
      ],
    );
  }
}
