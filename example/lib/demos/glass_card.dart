import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of the experimental [CNGlassCard]: a default card and a tinted
/// one that breathes and has a spotlight following the pointer.
class GlassCardDemo extends StatelessWidget {
  /// Creates the demo.
  const GlassCardDemo({super.key});

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return const DemoPage(
      title: 'CNGlassCard',
      children: [
        DemoLabel('Default'),
        CNGlassCard(child: Text('A glass card')),
        DemoLabel('Tinted, breathing, touch spotlight, larger corners'),
        CNGlassCard(
          tint: demoAccent,
          breathing: true,
          spotlight: CNSpotlightMode.touch,
          cornerRadius: 28,
          padding: EdgeInsets.all(28),
          child: Text('Drag across me'),
        ),
      ],
    );
  }
}
