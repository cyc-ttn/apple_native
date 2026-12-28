import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNSearchScaffold], which lays out everything under the title
/// row: a native tab bar with a search tab on iOS, tabs and a search
/// field in the window toolbar on macOS.
class SearchScaffoldDemo extends StatefulWidget {
  /// Creates the demo.
  const SearchScaffoldDemo({super.key});

  /// Creates the demo's state.
  @override
  State<SearchScaffoldDemo> createState() => _SearchScaffoldDemoState();
}

/// Holds the selected tab and what the search reported.
class _SearchScaffoldDemoState extends State<SearchScaffoldDemo> {
  /// The selected tab.
  int _index = 0;

  /// Whether the tabs are tinted (iOS; macOS toolbars keep the accent).
  bool _tinted = false;

  /// The search text last reported.
  String _query = '';

  /// The search text last submitted.
  String _submitted = '';

  /// Whether the search is active.
  bool _active = false;

  /// Builds the content of a tab: what the scaffold reported so far.
  Widget _buildTab(String name) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text('$name tab, currentIndex: $_index'),
          Text('search active: $_active'),
          Text('onSearchChanged: "$_query"'),
          Text('onSearchSubmit: "$_submitted"'),
          const DemoLabel('Tinted (iOS)'),
          CNSwitch(
            value: _tinted,
            onChanged: (value) => setState(() => _tinted = value),
          ),
        ],
      ),
    );
  }

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNSearchScaffold',
      body: CNSearchScaffold(
        items: const [
          CNSearchScaffoldItem(label: 'Home', icon: CNSymbol('house')),
          CNSearchScaffoldItem(
            label: 'Browse',
            icon: CNSymbol('square.grid.2x2'),
          ),
          CNSearchScaffoldItem(
            label: 'Search',
            icon: CNSymbol('magnifyingglass'),
            isSearchTab: true,
          ),
        ],
        currentIndex: _index,
        onTap: (index) => setState(() => _index = index),
        tint: _tinted ? demoAccent : null,
        searchPlaceholder: 'Search fruit',
        onSearchChanged: (query) => setState(() => _query = query),
        onSearchSubmit: (query) => setState(() => _submitted = query),
        onSearchActiveChanged: (active) => setState(() => _active = active),
        children: [_buildTab('Home'), _buildTab('Browse'), _buildTab('Search')],
      ),
    );
  }
}
