import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [LiquidGlassContainer]: the default capsule and a tinted,
/// interactive rounded rectangle made with the `liquidGlass` extension.
class LiquidGlassContainerDemo extends StatelessWidget {
  /// Creates the demo.
  const LiquidGlassContainerDemo({super.key});

  /// Builds the content put on the glass, showing [text].
  Widget _buildContent(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: Text(text),
    );
  }

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'LiquidGlassContainer',
      children: [
        const DemoLabel('Default: a regular glass capsule'),
        LiquidGlassContainer(
          config: const LiquidGlassConfig(),
          child: _buildContent('Regular capsule'),
        ),
        const DemoLabel('Clear glass, rounded rectangle, tinted, interactive'),
        _buildContent('Tinted rectangle').liquidGlass(
          effect: CNGlassEffect.clear,
          shape: CNGlassEffectShape.rect,
          cornerRadius: 12,
          tint: demoAccent,
          interactive: true,
        ),
        const DemoLabel('Prominent glass circle'),
        LiquidGlassContainer(
          config: const LiquidGlassConfig(
            effect: CNGlassEffect.prominent,
            shape: CNGlassEffectShape.circle,
          ),
          child: const SizedBox(
            width: 64,
            height: 64,
            child: Center(child: Text('64')),
          ),
        ),
      ],
    );
  }
}
