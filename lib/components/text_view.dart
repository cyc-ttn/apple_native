import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A native multi-line text field (`UITextView`) that takes images pasted
/// as well as text: from the edit menu's Paste and from a paste the
/// keyboard suggests, without iOS asking leave to read the pasteboard, as a
/// paste the user asked for needs none.
///
/// The text stays plain: an image pasted never lands in it, but reaches
/// [onPastedImages] as PNG bytes, with the path it came by (`paste:`, from
/// the edit menu; `itemProviders`, a paste handed over as item providers;
/// `attachment`, an image typed in, taken only when [attributed]).
///
/// iOS only: elsewhere it throws [UnsupportedError].
class CNTextView extends StatefulWidget {
  /// Creates the field, showing [text] at first.
  const CNTextView({
    required this.height,
    required this.onPastedImages,
    this.text = '',
    this.onChanged,
    this.fontSize = 17,
    this.attributed = false,
    super.key,
  });

  /// The text shown at first.
  final String text;

  /// The field's height.
  final double height;

  /// The size of its text.
  final double fontSize;

  /// Whether the field takes attributed text, so the keyboard can type
  /// images (stickers, Genmoji) into it; they are taken out at once and
  /// reported as pasted.
  final bool attributed;

  /// Called with the text as the user changes it.
  final ValueChanged<String>? onChanged;

  /// Called with the images pasted, each's PNG bytes, and the path they
  /// came by.
  final void Function(List<Uint8List> images, String via) onPastedImages;

  /// Creates the field's state.
  @override
  State<CNTextView> createState() => _CNTextViewState();
}

/// Holds the channel to the native field.
class _CNTextViewState extends State<CNTextView> {
  /// The native field's channel, once it is made.
  MethodChannel? _channel;

  /// Builds the native field.
  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      throw UnsupportedError('CNTextView is only on iOS');
    }
    return SizedBox(
      height: widget.height,
      child: UiKitView(
        viewType: 'CupertinoNativeTextView',
        creationParamsCodec: const StandardMessageCodec(),
        creationParams: <String, Object>{
          'text': widget.text,
          'fontSize': widget.fontSize,
          'attributed': widget.attributed,
          'isDark': MediaQuery.platformBrightnessOf(context) == Brightness.dark,
        },
        onPlatformViewCreated: _created,
        // The field takes every touch: taps place the caret, drags select
        // and scroll, and a long press brings up the edit menu.
        gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
          Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
        },
      ),
    );
  }

  /// Listens to the field made as [id].
  void _created(int id) {
    final channel = MethodChannel('CupertinoNativeTextView_$id');
    _channel = channel;
    channel.setMethodCallHandler(_heard);
  }

  /// Hands on what the field says.
  Future<void> _heard(MethodCall call) async {
    final arguments = call.arguments as Map<Object?, Object?>;
    switch (call.method) {
      case 'textChanged':
        widget.onChanged?.call(arguments['text']! as String);
      case 'pastedImages':
        widget.onPastedImages([
          for (final image in arguments['images']! as List) image as Uint8List,
        ], arguments['via']! as String);
    }
  }

  /// Stops listening.
  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }
}
