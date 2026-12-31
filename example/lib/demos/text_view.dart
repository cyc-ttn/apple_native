import 'dart:typed_data';

import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNTextView]: a plain field and one taking attributed text,
/// each showing the images pasted into it and the path they came by.
class TextViewDemo extends StatefulWidget {
  /// Creates the demo.
  const TextViewDemo({super.key});

  /// Creates the demo's state.
  @override
  State<TextViewDemo> createState() => _TextViewDemoState();
}

/// Holds what each field has heard.
class _TextViewDemoState extends State<TextViewDemo> {
  /// What each field's pastes were, newest first, by field.
  final Map<String, List<String>> _heard = {'Plain': [], 'Attributed': []};

  /// The last image pasted into each field.
  final Map<String, Uint8List> _last = {};

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNTextView',
      children: [
        for (final (name, attributed) in [
          ('Plain', false),
          ('Attributed', true),
        ]) ...[
          DemoLabel(name),
          CNTextView(
            height: 120,
            attributed: attributed,
            onPastedImages: (images, via) => setState(() {
              _heard[name]!.insert(0, '${images.length} image(s) via $via');
              if (images.isNotEmpty) _last[name] = images.first;
            }),
          ),
          for (final line in _heard[name]!) Text(line),
          if (_last[name] case final image?)
            SizedBox(height: 120, child: Image.memory(image)),
        ],
      ],
    );
  }
}
