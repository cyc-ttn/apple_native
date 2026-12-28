import 'package:apple_native/apple_native.dart';
import 'package:apple_native/utils/popup_menu_encoder.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

/// Inline and palette submenus, their element size, and items that keep the
/// menu open.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  int? argb(Color? c) => c?.toARGB32();

  group('encodePopupMenuEntries', () {
    test('a menu that uses none of them sends none of their keys', () {
      final encoded = encodePopupMenuEntries(const [
        CNPopupMenuItem(label: 'Copy'),
        CNPopupMenuSubmenu(
          label: 'Share',
          items: [CNPopupMenuItem(label: 'Mail')],
        ),
      ], resolveColor: argb);

      expect(encoded.containsKey('keepsMenuPresented'), isFalse);
      expect(encoded.containsKey('submenuStyles'), isFalse);
      expect(encoded.containsKey('elementSizes'), isFalse);
    });

    test('styles, sizes and kept items are sent slot by slot', () {
      final encoded = encodePopupMenuEntries(const [
        CNPopupMenuItem(label: 'Zoom in', keepsMenuPresented: true),
        CNPopupMenuDivider(),
        CNPopupMenuSubmenu(
          label: 'Format',
          style: CNPopupMenuSubmenuStyle.palette,
          elementSize: CNPopupMenuElementSize.small,
          items: [
            CNPopupMenuItem(label: 'Bold', icon: CNSymbol('bold')),
            CNPopupMenuItem(label: 'Italic', icon: CNSymbol('italic')),
          ],
        ),
        CNPopupMenuSubmenu(
          label: 'Sort',
          style: CNPopupMenuSubmenuStyle.inline,
          items: [CNPopupMenuItem(label: 'Name')],
        ),
      ], resolveColor: argb);

      expect(encoded['keepsMenuPresented'], [true, false, false, false]);
      expect(encoded['submenuStyles'], [null, null, 'palette', 'inline']);
      expect(encoded['elementSizes'], [null, null, 'small', null]);
    });
  });
}
