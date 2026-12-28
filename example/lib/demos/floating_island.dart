import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNFloatingIsland] (iOS only): a default island that opens on
/// tap, and a tinted one at the bottom of its box driven by a controller.
class FloatingIslandDemo extends StatefulWidget {
  /// Creates the demo.
  const FloatingIslandDemo({super.key});

  /// Creates the demo's state.
  @override
  State<FloatingIslandDemo> createState() => _FloatingIslandDemoState();
}

/// Holds the expand state of each island.
class _FloatingIslandDemoState extends State<FloatingIslandDemo> {
  /// Opens and closes the default island when it is tapped.
  final CNFloatingIslandController _plain = CNFloatingIslandController();

  /// Opens and closes the tinted island from the button.
  final CNFloatingIslandController _tinted = CNFloatingIslandController();

  /// Whether the default island is open.
  bool _plainExpanded = false;

  /// Whether the tinted island is open.
  bool _tintedExpanded = false;

  /// Builds the box an island floats in.
  Widget _buildStage(Widget island) {
    return Container(
      height: 180,
      color: const Color(0x33808080),
      child: island,
    );
  }

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNFloatingIsland',
      children: [
        const DemoLabel('Default: tap it to open and close it'),
        _buildStage(
          CNFloatingIsland(
            controller: _plain,
            collapsed: const Center(child: Text('Now playing')),
            expanded: const Center(child: Text('Song title\nArtist')),
            onTap: _plain.toggle,
            onExpandStateChanged: (expanded) =>
                setState(() => _plainExpanded = expanded),
          ),
        ),
        Text('expanded: $_plainExpanded'),
        const DemoLabel('Tinted, at the bottom, sized, from a controller'),
        _buildStage(
          CNFloatingIsland(
            controller: _tinted,
            position: CNFloatingIslandPosition.bottom,
            tint: demoAccent,
            collapsedWidth: 160,
            expandedWidth: 260,
            expandedHeight: 120,
            collapsed: const Center(child: Text('Timer')),
            expanded: const Center(child: Text('04:59 left')),
            onExpandStateChanged: (expanded) =>
                setState(() => _tintedExpanded = expanded),
          ),
        ),
        CNButton(label: 'Toggle', onPressed: _tinted.toggle),
        Text('expanded: $_tintedExpanded'),
      ],
    );
  }
}
