import 'package:apple_native/apple_native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hosts a controlled [CNPageControl] whose page follows its onChanged.
class _Host extends StatefulWidget {
  const _Host();

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  int page = 2;
  int pages = 5;
  final picks = <int>[];

  void update(VoidCallback fn) => setState(fn);

  @override
  Widget build(BuildContext context) => CupertinoApp(
    home: Center(
      child: SizedBox(
        width: 300,
        child: CNPageControl(
          numberOfPages: pages,
          currentPage: page,
          semanticLabel: 'Slides',
          onChanged: (p) {
            picks.add(p);
            setState(() => page = p);
          },
        ),
      ),
    ),
  );
}

/// A PageView with a CNPageControl driving it through its controller.
class _PagerHost extends StatelessWidget {
  const _PagerHost({required this.controller, required this.picks});

  final PageController controller;
  final List<int> picks;

  @override
  Widget build(BuildContext context) => CupertinoApp(
    home: Column(
      children: [
        SizedBox(
          height: 200,
          child: PageView(
            controller: controller,
            children: [
              for (var i = 0; i < 5; i++) Center(child: Text('Slide $i')),
            ],
          ),
        ),
        SizedBox(
          width: 300,
          child: CNPageControl(
            numberOfPages: 5,
            controller: controller,
            semanticLabel: 'Slides',
            onChanged: picks.add,
          ),
        ),
      ],
    ),
  );
}

void main() {
  testWidgets('CNPageControl throws off iOS', (tester) async {
    await tester.pumpWidget(const _Host());
    expect(tester.takeException(), isUnsupportedError);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  group('CNPageControl native', () {
    late List<MethodCall> calls;
    late int viewId;

    void mockNative(WidgetTester tester) {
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
          MethodChannel('CupertinoNativePageControl_$id'),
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
            MethodChannel('CupertinoNativePageControl_$id'),
            null,
          );
        }
      });
    }

    /// Removes the view and the platform override inside the test body, as
    /// the binding checks the override is unset when the body returns.
    Future<void> finish(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    }

    Map<Object?, Object?> creationParams() {
      final create = calls.lastWhere((c) => c.method == 'create');
      final bytes = (create.arguments as Map)['params'] as Uint8List;
      return const StandardMessageCodec().decodeMessage(
            ByteData.sublistView(bytes),
          )
          as Map<Object?, Object?>;
    }

    List<String> sent() => [
      for (final c in calls)
        if (c.method != 'create') '${c.method} ${c.arguments}',
    ];

    Future<void> nativePick(
      WidgetTester tester,
      int page, {
      bool continuous = false,
    }) => tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'CupertinoNativePageControl_$viewId',
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('pageChanged', {'page': page, 'continuous': continuous}),
      ),
      (_) {},
    );

    testWidgets(
      'creates the view with every option and the theme dot colours',
      (tester) async {
        mockNative(tester);
        await tester.pumpWidget(const _Host());
        await tester.pumpAndSettle();
        expect(creationParams(), {
          'numberOfPages': 5,
          'currentPage': 2,
          'backgroundStyle': 'automatic',
          'hidesForSinglePage': false,
          'allowsContinuousInteraction': true,
          'enabled': true,
          'semanticLabel': 'Slides',
          'isDark': false,
          'style': {
            // CupertinoColors.tertiaryLabel and label, light.
            'pageIndicatorTint': 0x4C3C3C43,
            'currentPageIndicatorTint': 0xFF000000,
          },
        });
        expect(tester.getSize(find.byType(UiKitView)).width, 300);
        expect(sent(), isEmpty, reason: 'nothing changed since creation');
        await finish(tester);
      },
      skip: !(PlatformVersion.isIOS || PlatformVersion.isMacOS),
    );

    testWidgets(
      'has a finite width in a Row, and sends the count before the page',
      (tester) async {
        mockNative(tester);
        final count = ValueNotifier<int>(3);
        await tester.pumpWidget(
          CupertinoApp(
            home: Row(
              children: [
                ValueListenableBuilder<int>(
                  valueListenable: count,
                  builder: (_, n, _) => CNPageControl(
                    numberOfPages: n,
                    currentPage: n - 1,
                    onChanged: (_) {},
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        final width = tester.getSize(find.byType(UiKitView)).width;
        expect(width, greaterThan(3 * 16));
        expect(width, lessThan(120));

        count.value = 6;
        await tester.pumpAndSettle();
        expect(sent(), [
          'setNumberOfPages {numberOfPages: 6}',
          'setCurrentPage {currentPage: 5}',
        ]);
        await finish(tester);
      },
      skip: !(PlatformVersion.isIOS || PlatformVersion.isMacOS),
    );

    testWidgets(
      'a native tap animates the PageView without stepping the dots back',
      (tester) async {
        mockNative(tester);
        final controller = PageController();
        addTearDown(controller.dispose);
        final picks = <int>[];
        await tester.pumpWidget(
          _PagerHost(controller: controller, picks: picks),
        );
        await tester.pumpAndSettle();

        await nativePick(tester, 3);
        await tester.pumpAndSettle();
        expect(controller.page, 3);
        expect(picks, [3]);
        expect(
          sent(),
          isEmpty,
          reason: 'the pages the animation passes are not sent to the dots',
        );

        // A scrub jumps the PageView.
        await nativePick(tester, 1, continuous: true);
        await tester.pump();
        expect(controller.page, 1);

        // A swipe on the PageView moves the native dots.
        await tester.fling(find.text('Slide 1'), const Offset(-400, 0), 1000);
        await tester.pumpAndSettle();
        expect(sent(), ['setCurrentPage {currentPage: 2}']);
        await finish(tester);
      },
      skip: !(PlatformVersion.isIOS || PlatformVersion.isMacOS),
    );
  });
}
