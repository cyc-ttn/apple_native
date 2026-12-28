import 'dart:typed_data';

import 'package:apple_native/apple_native.dart';
import 'package:apple_native/utils/popup_menu_encoder.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

/// Subtitles and submenus in `CNPopupMenuButton`, and `onPathSelected`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  int? argb(Color? c) => c?.toARGB32();

  group('encodePopupMenuEntries', () {
    test('a menu without subtitles or submenus keeps its keys and values', () {
      const asset = CNImageAsset('assets/icons/star.svg', size: 22);
      const items = <CNPopupMenuEntry>[
        CNPopupMenuItem(
          label: 'Copy',
          icon: CNSymbol('doc.on.doc', size: 18, color: Color(0xFF112233)),
          checked: true,
        ),
        CNPopupMenuDivider(),
        CNPopupMenuItem(label: 'Star', imageAsset: asset),
        CNPopupMenuItem(label: 'Delete', isDestructive: true, enabled: false),
      ];

      final encoded = encodePopupMenuEntries(items, resolveColor: argb);

      // The keys and values `CNPopupMenuButton` sent before submenus existed.
      expect(encoded, {
        'labels': ['Copy', '', 'Star', 'Delete'],
        'sfSymbols': ['doc.on.doc', '', '', ''],
        'customIconBytes': [null, null, null, null],
        'customIconColors': [null, null, null, null],
        'imageAssetPaths': ['', '', 'assets/icons/star.svg', ''],
        'imageAssetData': [null, null, null, null],
        'imageAssetFormats': ['', '', 'svg', ''],
        'isDivider': [false, true, false, false],
        'enabled': [true, false, true, false],
        'checked': [true, false, false, false],
        'isDestructive': [false, false, false, true],
        'sfSymbolSizes': [18.0, null, 22.0, null],
        'sfSymbolColors': [0xFF112233, null, null, null],
        'sfSymbolRenderingModes': [null, null, null, null],
        'sfSymbolPaletteColors': [null, null, null, null],
        'sfSymbolGradientEnabled': [null, null, null, null],
      });
    });

    test('setItems leaves out the top level custom icons, as before', () {
      final encoded = encodePopupMenuEntries(
        const [CNPopupMenuItem(label: 'A')],
        resolveColor: argb,
        includeCustomIcons: false,
      );

      expect(encoded.containsKey('customIconBytes'), isFalse);
      expect(encoded.containsKey('customIconColors'), isFalse);
    });

    test('subtitles and submenus are encoded level by level', () {
      const items = <CNPopupMenuEntry>[
        CNPopupMenuItem(label: 'Name', subtitle: 'A to Z'),
        CNPopupMenuDivider(),
        CNPopupMenuSubmenu(
          label: 'Export',
          subtitle: '3 formats',
          icon: CNSymbol('square.and.arrow.up'),
          items: [
            CNPopupMenuItem(label: 'PDF'),
            CNPopupMenuSubmenu(
              label: 'Spreadsheet',
              items: [CNPopupMenuItem(label: 'CSV', subtitle: 'Semicolons')],
            ),
          ],
        ),
      ];

      final encoded = encodePopupMenuEntries(items, resolveColor: argb);

      expect(encoded['labels'], ['Name', '', 'Export']);
      expect(encoded['sfSymbols'], ['', '', 'square.and.arrow.up']);
      expect(encoded['subtitles'], ['A to Z', '', '3 formats']);
      expect(encoded['isSubmenu'], [false, false, true]);
      final submenus = encoded['submenus']! as List;
      expect(submenus[0], isNull);
      expect(submenus[1], isNull);

      final export = submenus[2] as Map<String, Object?>;
      expect(export['labels'], ['PDF', 'Spreadsheet']);
      expect(export['isSubmenu'], [false, true]);
      // A level with no subtitle still sends them when it has a submenu.
      expect(export['subtitles'], ['', '']);

      final spreadsheet =
          (export['submenus']! as List)[1] as Map<String, Object?>;
      expect(spreadsheet['labels'], ['CSV']);
      expect(spreadsheet['subtitles'], ['Semicolons']);
      expect(spreadsheet.containsKey('isSubmenu'), isFalse);
    });

    test('custom icons stay on their own entry after a divider', () {
      // Before, icons were looked up with a counter that skipped dividers in
      // one list and not in the other, so `B` got the divider's empty slot.
      const a = CNPopupMenuItem(label: 'A', customIcon: CupertinoIcons.heart);
      const b = CNPopupMenuItem(label: 'B', customIcon: CupertinoIcons.star);
      const child = CNPopupMenuItem(
        label: 'C',
        customIcon: CupertinoIcons.bell,
      );
      const submenu = CNPopupMenuSubmenu(label: 'More', items: [child]);
      final bytesA = Uint8List.fromList([1]);
      final bytesB = Uint8List.fromList([2]);
      final bytesC = Uint8List.fromList([3]);

      final encoded = encodePopupMenuEntries(
        const [a, CNPopupMenuDivider(), b, submenu],
        resolveColor: argb,
        customIconBytes: {
          popupMenuIconKey(a)!: bytesA,
          popupMenuIconKey(b)!: bytesB,
          popupMenuIconKey(child)!: bytesC,
        },
      );

      expect(encoded['customIconBytes'], [bytesA, null, bytesB, null]);
      final more = (encoded['submenus']! as List)[3] as Map<String, Object?>;
      expect(more['customIconBytes'], [bytesC]);
    });

    test('submenus carry their custom icons in setItems too', () {
      const child = CNPopupMenuItem(
        label: 'C',
        customIcon: CupertinoIcons.bell,
      );
      final bytes = Uint8List.fromList([3]);

      final encoded = encodePopupMenuEntries(
        const [
          CNPopupMenuSubmenu(label: 'More', items: [child]),
        ],
        resolveColor: argb,
        customIconBytes: {popupMenuIconKey(child)!: bytes},
        includeCustomIcons: false,
      );

      final more = (encoded['submenus']! as List)[0] as Map<String, Object?>;
      expect(more['customIconBytes'], [bytes]);
    });
  });

  testWidgets('CNPopupMenuButton throws off iOS and macOS', (tester) async {
    await tester.pumpWidget(
      CupertinoApp(
        home: Center(
          child: CNPopupMenuButton(
            buttonLabel: 'Sort',
            items: const [CNPopupMenuItem(label: 'Name')],
            onSelected: (_) {},
          ),
        ),
      ),
    );
    expect(tester.takeException(), isUnsupportedError);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  group('CNPopupMenuButton callbacks', () {
    test('needs onSelected or onPathSelected', () {
      expect(
        () => CNPopupMenuButton(
          buttonLabel: 'Sort',
          items: const [CNPopupMenuItem(label: 'A')],
        ),
        throwsAssertionError,
      );
      expect(
        () => CNPopupMenuButton.icon(
          buttonIcon: const CNSymbol('ellipsis'),
          items: const [CNPopupMenuItem(label: 'A')],
        ),
        throwsAssertionError,
      );
    });

    testWidgets(
      'a submenu without onPathSelected is reported',
      (tester) async {
        await tester.pumpWidget(
          CupertinoApp(
            home: Center(
              child: CNPopupMenuButton(
                buttonLabel: 'Sort',
                items: const [
                  CNPopupMenuSubmenu(
                    label: 'Export',
                    items: [CNPopupMenuItem(label: 'PDF')],
                  ),
                ],
                onSelected: (_) {},
              ),
            ),
          ),
        );

        expect(tester.takeException(), isAssertionError);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );
  });
}
