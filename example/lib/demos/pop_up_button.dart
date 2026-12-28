import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNPopUpButton]: a default pop-up button and a tinted one with
/// icons and a section.
class PopUpButtonDemo extends StatefulWidget {
  /// Creates the demo.
  const PopUpButtonDemo({super.key});

  /// Creates the demo's state.
  @override
  State<PopUpButtonDemo> createState() => _PopUpButtonDemoState();
}

/// Holds the value of each pop-up button.
class _PopUpButtonDemoState extends State<PopUpButtonDemo> {
  /// The value of the default button.
  String _size = 'm';

  /// The value of the tinted button.
  String _layout = 'list';

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNPopUpButton',
      children: [
        const DemoLabel('Default'),
        CNPopUpButton<String>(
          value: _size,
          items: const [
            CNPopUpButtonItem(value: 's', label: 'Small'),
            CNPopUpButtonItem(value: 'm', label: 'Medium'),
            CNPopUpButtonItem(value: 'l', label: 'Large'),
          ],
          onChanged: (value) => setState(() => _size = value),
        ),
        Text('value: $_size'),
        const DemoLabel('Tinted glass, icons, a section'),
        CNPopUpButton<String>(
          value: _layout,
          buttonStyle: CNButtonStyle.glass,
          tint: demoAccent,
          items: const [
            CNPopUpButtonItem(
              value: 'list',
              label: 'List',
              icon: CNSymbol('list.bullet'),
            ),
            CNPopUpButtonItem(
              value: 'grid',
              label: 'Grid',
              icon: CNSymbol('square.grid.2x2'),
            ),
            CNPopUpButtonSection(
              title: 'More',
              items: [
                CNPopUpButtonItem(value: 'columns', label: 'Columns'),
                CNPopUpButtonItem(
                  value: 'gallery',
                  label: 'Gallery',
                  enabled: false,
                ),
              ],
            ),
          ],
          onChanged: (value) => setState(() => _layout = value),
        ),
        Text('value: $_layout'),
      ],
    );
  }
}
