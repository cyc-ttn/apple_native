import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNFoldable]: a [CNFoldableScope] around a page that prints
/// the foldable state. Anything but an iPhone Duo reports unsupported.
class FoldableDemo extends StatelessWidget {
  /// Creates the demo.
  const FoldableDemo({super.key});

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return const CNFoldableScope(child: _FoldableState());
  }
}

/// Prints the state of the nearest [CNFoldableScope] and rebuilds when
/// it changes.
class _FoldableState extends StatelessWidget {
  /// Creates the state printout.
  const _FoldableState();

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    final state = CNFoldable.of(context);
    final hinge = state.hinge;
    final features = MediaQuery.displayFeaturesOf(context);
    return DemoPage(
      title: 'CNFoldable',
      children: [
        const DemoLabel('CNFoldable.of(context), inside a CNFoldableScope'),
        Text('isSupported: ${state.isSupported}'),
        Text('isFoldable: ${state.isFoldable}'),
        Text('hinge status: ${hinge?.status.name}'),
        Text('hinge angle: ${hinge?.angle}'),
        Text('verticalBarSide: ${state.verticalBarSide.name}'),
        Text('hasVerticalBar: ${state.hasVerticalBar}'),
        Text('activeFold: ${state.activeFold}'),
        Text('regions: ${state.regions.length}'),
        for (final region in state.regions) Text('$region'),
        const DemoLabel('Added by the scope to MediaQuery.displayFeatures'),
        Text('displayFeatures: ${features.length}'),
      ],
    );
  }
}
