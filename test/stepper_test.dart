import 'package:apple_native/apple_native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hosts a [CNStepper] whose value follows its own onChanged, like an app.
class _Host extends StatefulWidget {
  const _Host({super.key});

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  double value = 5;
  double min = 0;
  double max = 10;
  Color? color;
  Brightness brightness = Brightness.light;
  final changes = <double>[];

  void update(VoidCallback fn) => setState(fn);

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQueryData(platformBrightness: brightness),
    child: CupertinoApp(
      home: Center(
        child: CNStepper(
          value: value,
          min: min,
          max: max,
          color: color,
          semanticLabel: 'Guests',
          onChanged: (v) {
            changes.add(v);
            setState(() => value = v);
          },
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('CNStepper throws UnsupportedError off iOS and macOS', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CNStepper(value: 5, onChanged: (_) {}),
      ),
    );
    expect(tester.takeException(), isUnsupportedError);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  group('CNStepper native', () {
    late List<MethodCall> calls;
    late int viewId;

    Future<GlobalKey<_HostState>> pumpNative(WidgetTester tester) async {
      calls = <MethodCall>[];
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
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
          MethodChannel('CupertinoNativeStepper_$id'),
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
            MethodChannel('CupertinoNativeStepper_$id'),
            null,
          );
        }
      });
      final key = GlobalKey<_HostState>();
      await tester.pumpWidget(_Host(key: key));
      await tester.pumpAndSettle();
      return key;
    }

    Map<Object?, Object?> creationParams() {
      final create = calls.firstWhere((c) => c.method == 'create');
      final bytes = (create.arguments as Map)['params'] as Uint8List;
      return const StandardMessageCodec().decodeMessage(
            ByteData.sublistView(bytes),
          )
          as Map<Object?, Object?>;
    }

    /// Removes the view and the platform override inside the test body, as
    /// the binding checks the override is unset when the body returns.
    Future<void> finish(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    }

    List<MethodCall> sent() =>
        calls.where((c) => c.method != 'create').toList();

    testWidgets(
      'creates a fixed-size view with every option',
      (tester) async {
        await pumpNative(tester);
        expect(creationParams(), {
          'value': 5.0,
          'min': 0.0,
          'max': 10.0,
          'step': 1.0,
          'wraps': false,
          'autorepeat': true,
          'enabled': true,
          'semanticLabel': 'Guests',
          'isDark': false,
          'style': <Object?, Object?>{},
        });
        expect(tester.getSize(find.byType(UiKitView)), const Size(94, 32));
        expect(sent(), isEmpty, reason: 'nothing changed since creation');
        await finish(tester);
      },
    );

    testWidgets(
      'sends the range before the value it clamps',
      (tester) async {
        final key = await pumpNative(tester);
        key.currentState!.update(() {
          key.currentState!
            ..min = 20
            ..max = 30
            ..value = 25;
        });
        await tester.pumpAndSettle();
        expect(sent().map((c) => c.method), ['setRange', 'setValue']);
        expect(sent().first.arguments, {'min': 20.0, 'max': 30.0});
        expect(sent().last.arguments, {'value': 25.0});
        await finish(tester);
      },
    );

    testWidgets(
      'reports a native step without sending it back',
      (tester) async {
        final key = await pumpNative(tester);
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          'CupertinoNativeStepper_$viewId',
          const StandardMethodCodec().encodeMethodCall(
            const MethodCall('valueChanged', {'value': 6.0}),
          ),
          (_) {},
        );
        await tester.pumpAndSettle();
        expect(key.currentState!.changes, [6.0]);
        expect(sent(), isEmpty);
        await finish(tester);
      },
    );

    testWidgets(
      'follows the brightness and clears a removed tint',
      (tester) async {
        final key = await pumpNative(tester);
        key.currentState!.update(
          () => key.currentState!.color = const Color(0xFFFF2D55),
        );
        await tester.pumpAndSettle();
        key.currentState!.update(() => key.currentState!.color = null);
        await tester.pumpAndSettle();
        key.currentState!.update(
          () => key.currentState!.brightness = Brightness.dark,
        );
        await tester.pumpAndSettle();
        expect(sent().map((c) => '${c.method} ${c.arguments}'), [
          'setStyle {tint: ${0xFFFF2D55}}',
          'setStyle {tint: null}',
          'setBrightness {isDark: true}',
        ]);
        await finish(tester);
      },
    );
  });
}
