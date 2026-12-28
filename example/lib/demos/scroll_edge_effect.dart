import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNScrollEdgeEffect] (iOS only): the default soft effect at
/// the top of a list, shown while content is scrolled under it, and a
/// hard one at the bottom that always shows.
class ScrollEdgeEffectDemo extends StatefulWidget {
  /// Creates the demo.
  const ScrollEdgeEffectDemo({super.key});

  /// Creates the demo's state.
  @override
  State<ScrollEdgeEffectDemo> createState() => _ScrollEdgeEffectDemoState();
}

/// Holds the list's scroll controller, which the top effect follows.
class _ScrollEdgeEffectDemoState extends State<ScrollEdgeEffectDemo> {
  /// Scrolls the list and tells the top effect when content is under it.
  final ScrollController _controller = ScrollController();

  /// Disposes the scroll controller.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DemoPage(
      title: 'CNScrollEdgeEffect',
      body: Stack(
        children: [
          ListView(
            controller: _controller,
            padding: EdgeInsets.fromLTRB(16, 0, 16, bottom + 60),
            children: [
              Text('isSupported: ${CNScrollEdgeEffect.isSupported}'),
              const DemoLabel('Top: default, follows the list. Scroll down.'),
              const DemoLabel('Bottom: hard style, 60 pt, always shown.'),
              for (var i = 1; i <= 40; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text('Row $i'),
                ),
            ],
          ),
          CNScrollEdgeEffect(controller: _controller, height: 24),
          CNScrollEdgeEffect(
            edge: CNScrollEdge.bottom,
            style: CNScrollEdgeStyle.hard,
            height: bottom + 60,
          ),
        ],
      ),
    );
  }
}
