import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hosts a [CNTextView] in a fixed-width column and records what it
/// reports.
class _Host extends StatefulWidget {
  /// Creates the host.
  const _Host({
    super.key,
    this.controller,
    this.padding = EdgeInsets.zero,
    this.autofocus = false,
  });

  /// Passed on to the field.
  final CNTextViewController? controller;

  /// Passed on to the field.
  final EdgeInsets padding;

  /// Passed on to the field.
  final bool autofocus;

  /// Creates the host's state.
  @override
  State<_Host> createState() => _HostState();
}

/// Holds what the field reported and the props a test changes.
class _HostState extends State<_Host> {
  /// What the field reported, in order.
  final events = <String>[];

  /// The images the field reported pasted.
  final pasted = <CNTextViewImage>[];

  /// The field's text colour, which a test changes.
  Color? textColor;

  /// Rebuilds after [fn].
  void update(VoidCallback fn) => setState(fn);

  /// Builds the field.
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 300,
        child: CNTextView(
          text: 'hello',
          controller: widget.controller,
          autofocus: widget.autofocus,
          fontSize: 10,
          minLines: 1,
          maxLines: 4,
          padding: widget.padding,
          textColor: textColor,
          placeholder: 'Message',
          onChanged: (text) => events.add('changed $text'),
          onSelectionChanged: (selection) => events.add(
            'selected ${selection.baseOffset}-${selection.extentOffset}',
          ),
          onFocusChanged: (focused) => events.add('focused $focused'),
          onImagesPasting: (count) => events.add('pasting $count'),
          onImagesPasted: (images) {
            events.add('pasted');
            pasted.addAll(images);
          },
          onImagePasteFailed: (message) => events.add('failed $message'),
        ),
      ),
    ),
  );
}

void main() {
  late List<MethodCall> calls;
  late int viewId;

  /// Builds the host on [platform] with the platform view and its channel
  /// mocked, recording every call the widget makes.
  Future<GlobalKey<_HostState>> pump(
    WidgetTester tester, {
    TargetPlatform platform = TargetPlatform.iOS,
    CNTextViewController? controller,
    EdgeInsets padding = EdgeInsets.zero,
    bool autofocus = false,
  }) async {
    calls = <MethodCall>[];
    debugDefaultTargetPlatformOverride = platform;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      if (call.method == 'create') {
        viewId = (call.arguments as Map)['id'] as int;
        calls.add(call);
      }
      return null;
    });
    for (var id = 0; id < 20; id++) {
      messenger.setMockMethodCallHandler(
        MethodChannel('CupertinoNativeTextView_$id'),
        (call) async {
          calls.add(call);
          return null;
        },
      );
    }
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      for (var id = 0; id < 20; id++) {
        messenger.setMockMethodCallHandler(
          MethodChannel('CupertinoNativeTextView_$id'),
          null,
        );
      }
    });
    final key = GlobalKey<_HostState>();
    await tester.pumpWidget(
      _Host(
        key: key,
        controller: controller,
        padding: padding,
        autofocus: autofocus,
      ),
    );
    await tester.pumpAndSettle();
    return key;
  }

  /// The creation parameters the widget sent.
  Map<Object?, Object?> creationParams() {
    final create = calls.firstWhere((c) => c.method == 'create');
    final bytes = (create.arguments as Map)['params'] as Uint8List;
    return const StandardMessageCodec().decodeMessage(
      ByteData.sublistView(bytes),
    ) as Map<Object?, Object?>;
  }

  /// The calls the widget made on the view's channel.
  List<MethodCall> sent() => calls.where((c) => c.method != 'create').toList();

  /// Sends [method] from the native view to the widget.
  Future<void> fromNative(
    WidgetTester tester,
    String method, [
    Object? args,
  ]) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'CupertinoNativeTextView_$viewId',
      const StandardMethodCodec().encodeMethodCall(MethodCall(method, args)),
      (_) {},
    );
    await tester.pumpAndSettle();
  }

  /// The field's height on screen.
  double height(WidgetTester tester) =>
      tester.getSize(find.byType(CNTextView)).height;

  /// Removes the view and the platform override inside the test body, as
  /// the binding checks the override is unset when the body returns.
  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  }

  testWidgets('creates the view with its text and look', (tester) async {
    await pump(tester, padding: const EdgeInsets.fromLTRB(1, 2, 3, 4));
    expect(find.byType(UiKitView), findsOneWidget);
    final params = creationParams();
    expect(params['text'], 'hello');
    expect(params['fontSize'], 10.0);
    expect(params['minLines'], 1);
    expect(params['maxLines'], 4);
    expect(params['placeholder'], 'Message');
    expect(params['paddingLeft'], 1.0);
    expect(params['paddingTop'], 2.0);
    expect(params['paddingRight'], 3.0);
    expect(params['paddingBottom'], 4.0);
    expect(params['isDark'], false);
    expect(sent(), isEmpty, reason: 'nothing changed since creation');
    await finish(tester);
  });

  testWidgets('is an AppKit view on macOS', (tester) async {
    await pump(tester, platform: TargetPlatform.macOS);
    expect(find.byType(AppKitView), findsOneWidget);
    await finish(tester);
  });

  testWidgets('starts one estimated line tall', (tester) async {
    await pump(tester, padding: const EdgeInsets.symmetric(vertical: 5));
    // 10pt text is estimated at 12pt a line, plus the padding.
    expect(height(tester), 22);
    await finish(tester);
  });

  testWidgets('follows the reported height between min and max lines', (
    tester,
  ) async {
    await pump(tester, padding: const EdgeInsets.symmetric(vertical: 5));

    await fromNative(tester, 'heightChanged', {
      'height': 40.0,
      'lineHeight': 15.0,
    });
    expect(height(tester), 40);

    // Shorter than one line plus padding: held at the minimum.
    await fromNative(tester, 'heightChanged', {
      'height': 3.0,
      'lineHeight': 15.0,
    });
    expect(height(tester), 25);

    // Taller than four lines plus padding: held at the maximum.
    await fromNative(tester, 'heightChanged', {
      'height': 500.0,
      'lineHeight': 15.0,
    });
    expect(height(tester), 70);
    await finish(tester);
  });

  testWidgets('reports the user\'s text and focus', (tester) async {
    final controller = CNTextViewController();
    final key = await pump(tester, controller: controller);
    await fromNative(tester, 'focusChanged', {'focused': true});
    await fromNative(tester, 'textChanged', {'text': 'hello there'});
    await fromNative(tester, 'focusChanged', {'focused': false});
    expect(key.currentState!.events, [
      'focused true',
      'changed hello there',
      'focused false',
    ]);
    expect(controller.text, 'hello there');
    expect(controller.isFocused, false);
    expect(sent(), isEmpty, reason: 'nothing reported is sent back');
    await finish(tester);
  });

  testWidgets('starts the view with the caret at the end of its text', (
    tester,
  ) async {
    final controller = CNTextViewController();
    await pump(tester, controller: controller);
    expect(creationParams()['selectionBase'], 5);
    expect(creationParams()['selectionExtent'], 5);
    expect(controller.selection, const TextSelection.collapsed(offset: 5));
    await finish(tester);
  });

  testWidgets('reports the selection an edit leaves after the text', (
    tester,
  ) async {
    final controller = CNTextViewController();
    final key = await pump(tester, controller: controller);
    await fromNative(tester, 'textChanged', {
      'text': 'hel lo',
      'selectionBase': 4,
      'selectionExtent': 4,
    });
    expect(key.currentState!.events, ['changed hel lo', 'selected 4-4']);
    expect(controller.selection, const TextSelection.collapsed(offset: 4));
    await finish(tester);
  });

  testWidgets('reports the user moving the caret and selecting', (
    tester,
  ) async {
    final controller = CNTextViewController();
    final key = await pump(tester, controller: controller);
    await fromNative(tester, 'selectionChanged', {
      'selectionBase': 2,
      'selectionExtent': 2,
    });
    await fromNative(tester, 'selectionChanged', {
      'selectionBase': 1,
      'selectionExtent': 4,
    });
    // The same selection again says nothing.
    await fromNative(tester, 'selectionChanged', {
      'selectionBase': 1,
      'selectionExtent': 4,
    });
    expect(key.currentState!.events, ['selected 2-2', 'selected 1-4']);
    expect(
      controller.selection,
      const TextSelection(baseOffset: 1, extentOffset: 4),
    );
    expect(sent(), isEmpty, reason: 'nothing reported is sent back');
    await finish(tester);
  });

  testWidgets('holds a reported selection within the text', (tester) async {
    final controller = CNTextViewController();
    await pump(tester, controller: controller);
    await fromNative(tester, 'selectionChanged', {
      'selectionBase': 9,
      'selectionExtent': 12,
    });
    expect(controller.selection, const TextSelection.collapsed(offset: 5));
    await finish(tester);
  });

  testWidgets('sets the text and the selection together', (tester) async {
    final controller = CNTextViewController();
    final key = await pump(tester, controller: controller);
    await controller.setText(
      'run /review now',
      selection: const TextSelection.collapsed(offset: 12),
    );
    await tester.pumpAndSettle();
    expect(sent().single.method, 'setText');
    expect(sent().single.arguments, {
      'text': 'run /review now',
      'selectionBase': 12,
      'selectionExtent': 12,
    });
    expect(controller.text, 'run /review now');
    expect(controller.selection, const TextSelection.collapsed(offset: 12));
    expect(
      key.currentState!.events,
      isNot(contains('selected 12-12')),
      reason: 'a selection set from Dart is not reported as the user\'s',
    );
    await finish(tester);
  });

  testWidgets('text set without a selection puts the caret at its end', (
    tester,
  ) async {
    final controller = CNTextViewController();
    await pump(tester, controller: controller);
    await controller.setText('from dart');
    expect(controller.selection, const TextSelection.collapsed(offset: 9));
    await finish(tester);
  });

  testWidgets('a selection set before the view is built is where it starts', (
    tester,
  ) async {
    final controller = CNTextViewController();
    await controller.setText(
      'early',
      selection: const TextSelection.collapsed(offset: 2),
    );
    await pump(tester, controller: controller);
    expect(creationParams()['selectionBase'], 2);
    expect(creationParams()['selectionExtent'], 2);
    expect(controller.selection, const TextSelection.collapsed(offset: 2));
    await finish(tester);
  });

  testWidgets('the controller drives the view without echoing', (tester) async {
    final controller = CNTextViewController();
    final key = await pump(tester, controller: controller);
    await controller.setText('from dart');
    await controller.focus();
    await controller.unfocus();
    await tester.pumpAndSettle();
    expect(sent().map((c) => c.method), ['setText', 'focus', 'unfocus']);
    expect(sent().first.arguments, {'text': 'from dart'});
    expect(controller.text, 'from dart');
    expect(
      key.currentState!.events,
      isNot(contains('changed from dart')),
      reason: 'text set from Dart is not reported as the user\'s',
    );
    await finish(tester);
  });

  testWidgets('text set before the view is built is the text it starts with', (
    tester,
  ) async {
    final controller = CNTextViewController();
    await controller.setText('early');
    await pump(tester, controller: controller);
    expect(creationParams()['text'], 'early');
    expect(controller.text, 'early');
    await finish(tester);
  });

  testWidgets('autofocus asks the view for the keyboard once it exists', (
    tester,
  ) async {
    await pump(tester, autofocus: true);
    expect(sent().map((c) => c.method), ['focus']);
    await finish(tester);
  });

  testWidgets('a changed look is sent to the view', (tester) async {
    final key = await pump(tester);
    key.currentState!.update(
      () => key.currentState!.textColor = const Color(0xFF112233),
    );
    await tester.pumpAndSettle();
    final setConfig = sent().singleWhere((c) => c.method == 'setConfig');
    expect((setConfig.arguments as Map)['textColor'], 0xFF112233);
    await finish(tester);
  });

  testWidgets('pasting, pasted and failed reach their callbacks', (
    tester,
  ) async {
    final key = await pump(tester);
    final bytes = Uint8List.fromList([1, 2, 3]);
    await fromNative(tester, 'pasting', {'count': 1});
    await fromNative(tester, 'pasted', {
      'images': [
        {
          'bytes': bytes,
          'mimeType': 'image/jpeg',
          'width': 640,
          'height': 480,
          'via': 'paste:',
        },
      ],
    });
    await fromNative(tester, 'pasting', {'count': 2});
    await fromNative(tester, 'failed', {'message': 'unreadable'});
    final state = key.currentState!;
    expect(state.events, [
      'pasting 1',
      'pasted',
      'pasting 2',
      'failed unreadable',
    ]);
    final image = state.pasted.single;
    expect(image.bytes, bytes);
    expect(image.mimeType, 'image/jpeg');
    expect(image.width, 640);
    expect(image.height, 480);
    expect(image.via, 'paste:');
    await finish(tester);
  });
}
