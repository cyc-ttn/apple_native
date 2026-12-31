import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNTextView]: a composer-like field that grows from one line to
/// six, with its text, its focus and the images pasted into it shown below.
class TextViewDemo extends StatefulWidget {
  /// Creates the demo.
  const TextViewDemo({super.key});

  /// Creates the demo's state.
  @override
  State<TextViewDemo> createState() => _TextViewDemoState();
}

/// Holds what the field last reported.
class _TextViewDemoState extends State<TextViewDemo> {
  /// Drives the field from the buttons.
  final CNTextViewController _controller = CNTextViewController();

  /// The text the field last reported.
  String _text = '';

  /// Whether the field has the keyboard.
  bool _focused = false;

  /// How many images are being encoded, shown as placeholders from the
  /// moment of the paste.
  int _pending = 0;

  /// The images pasted, oldest first.
  final List<CNTextViewImage> _images = [];

  /// Why the last paste failed, if it did.
  String? _failure;

  /// Sets the field's text from Dart. The field does not report it back
  /// through onChanged, so the page notes it itself.
  void _setText(String text) {
    _controller.setText(text);
    setState(() => _text = _controller.text);
  }

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    final foreground = demoForeground(context);
    return DemoPage(
      title: 'CNTextView',
      children: [
        const DemoLabel('Grows from 1 to 6 lines; paste a screenshot'),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: demoSecondary(context)),
            borderRadius: BorderRadius.circular(18),
          ),
          child: CNTextView(
            controller: _controller,
            placeholder: 'Message',
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            cursorColor: demoAccent,
            textColor: foreground,
            maxImageSide: 1568,
            imageQuality: 0.85,
            onChanged: (text) => setState(() => _text = text),
            onFocusChanged: (focused) => setState(() => _focused = focused),
            onImagesPasting: (count) => setState(() {
              _pending += count;
              _failure = null;
            }),
            onImagesPasted: (images) => setState(() {
              _pending -= images.length;
              _images.addAll(images);
            }),
            onImagePasteFailed: (message) => setState(() {
              _pending = 0;
              _failure = message;
            }),
          ),
        ),
        CNButton(
          label: 'Set text',
          onPressed: () => _setText('Set from Dart.\nA second line.'),
        ),
        CNButton(label: 'Clear', onPressed: () => _setText('')),
        CNButton(label: 'Focus', onPressed: _controller.focus),
        CNButton(label: 'Unfocus', onPressed: _controller.unfocus),
        Text('focused: $_focused'),
        Text('onChanged: "$_text"'),
        if (_pending > 0) Text('encoding $_pending image(s)…'),
        if (_failure case final failure?) Text('failed: $failure'),
        for (final image in _images.reversed) ...[
          Text(
            '${image.width}×${image.height} ${image.mimeType}, '
            '${image.bytes.length} bytes via ${image.via}',
          ),
          SizedBox(height: 120, child: Image.memory(image.bytes)),
        ],
      ],
    );
  }
}
