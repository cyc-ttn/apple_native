import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../style/sf_symbol.dart';
import '../utils/native_context_menu.dart';
import '../utils/platform_guard.dart';
import '../utils/theme_helper.dart';
import 'icon.dart';
import 'popup_menu_button.dart';

/// A widget that wraps a child and shows a popup menu on long press.
///
/// The long-press menu is drawn by Flutter over a dimmed backdrop, in the
/// system colours for the current brightness.
/// On macOS a secondary click (right click, two-finger click) on the child
/// also opens the menu, as a native `NSMenu` at the pointer: the Mac's
/// context-menu gesture. It shows the same items and dividers and reports
/// the same index to [onSelected]. For a native menu on iOS as well, with
/// submenus, use `CNContextMenu`. Throws [UnsupportedError] on any platform
/// but iOS and macOS.
///
/// Usage:
/// ```dart
/// CNPopupGesture(
///   items: [
///     CNPopupMenuItem(label: 'Copy', icon: CNSymbol('doc.on.doc')),
///     CNPopupMenuItem(label: 'Share', icon: CNSymbol('square.and.arrow.up')),
///   ],
///   onSelected: (index) => print('Selected: $index'),
///   child: Text('Long press me'),
/// )
/// ```
class CNPopupGesture extends StatelessWidget {
  /// Creates a popup gesture wrapper.
  const CNPopupGesture({
    super.key,
    required this.items,
    required this.onSelected,
    required this.child,
    this.overlayColor,
    this.enableHapticFeedback = true,
  });

  /// Menu items to show in the popup.
  final List<CNPopupMenuEntry> items;

  /// Called when an item is selected.
  final ValueChanged<int> onSelected;

  /// The widget to wrap.
  final Widget child;

  /// Color for the overlay backdrop. Defaults to semi-transparent black.
  final Color? overlayColor;

  /// Whether to provide haptic feedback on long press.
  final bool enableHapticFeedback;

  @override
  Widget build(BuildContext context) {
    requireApplePlatform('CNPopupGesture');
    return GestureDetector(
      onLongPress: () => _showPopup(context),
      onSecondaryTapUp: defaultTargetPlatform == TargetPlatform.macOS
          ? (details) => _showNativeMenu(context, details.globalPosition)
          : null,
      child: child,
    );
  }

  /// The macOS secondary-click menu. The long-press menu shows items and
  /// dividers only, so this one does too, and an item reports its index
  /// among the items, dividers excluded, as there.
  Future<void> _showNativeMenu(BuildContext context, Offset position) async {
    final entries = [
      for (final e in items)
        if (e is CNPopupMenuItem || e is CNPopupMenuDivider) e,
    ];
    final path = await showNativeContextMenu(
      context,
      items: entries,
      globalPosition: position,
    );
    if (path == null || path.length != 1) return;
    final chosen = path.single;
    if (chosen < 0 || chosen >= entries.length) return;
    if (entries[chosen] is! CNPopupMenuItem) return;
    onSelected(entries.take(chosen).whereType<CNPopupMenuItem>().length);
  }

  Future<void> _showPopup(BuildContext context) async {
    if (enableHapticFeedback) {
      // Provide haptic feedback on iOS
      HapticFeedback.mediumImpact();
    }

    // Get the render box of the widget
    final RenderBox? renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    // Show popup menu with overlay
    await showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: overlayColor ?? const Color(0x4D000000),
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (context, animation, secondaryAnimation) {
        return _CNPopupMenuOverlay(
          position: position,
          size: size,
          items: items,
          onSelected: (index) {
            Navigator.of(context).pop();
            onSelected(index);
          },
          animation: animation,
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }
}

/// Internal widget that displays the popup menu overlay
class _CNPopupMenuOverlay extends StatelessWidget {
  const _CNPopupMenuOverlay({
    required this.position,
    required this.size,
    required this.items,
    required this.onSelected,
    required this.animation,
  });

  final Offset position;
  final Size size;
  final List<CNPopupMenuEntry> items;
  final ValueChanged<int> onSelected;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isDark = ThemeHelper.isDark(context);

    // Calculate menu position (above the widget by default)
    const menuWidth = 220.0;
    final menuHeight = _calculateMenuHeight();

    double left = position.dx + (size.width / 2) - (menuWidth / 2);
    double top = position.dy - menuHeight - 8; // 8px gap

    // Keep menu within screen bounds
    if (left < 8) left = 8;
    if (left + menuWidth > screenSize.width - 8) {
      left = screenSize.width - menuWidth - 8;
    }

    // If menu would go above screen, show below instead
    if (top < 50) {
      top = position.dy + size.height + 8;
    }

    return Stack(
      children: [
        // Highlighted child widget
        Positioned(
          left: position.dx,
          top: position.dy,
          width: size.width,
          height: size.height,
          child: ScaleTransition(
            scale: Tween<double>(begin: 1.0, end: 1.05).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOut),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0x338E8E93),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),

        // Popup menu
        Positioned(
          left: left,
          top: top,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
            ),
            child: Container(
              width: menuWidth,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xF2000000)
                    : const Color(0xF2FFFFFF),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: _buildMenuItems(context),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  double _calculateMenuHeight() {
    var height = 0.0;
    for (final item in items) {
      if (item is CNPopupMenuItem) {
        height += 48.0; // Item height
      } else if (item is CNPopupMenuDivider) {
        height += 8.0; // Divider height
      }
    }
    return height;
  }

  List<Widget> _buildMenuItems(BuildContext context) {
    final widgets = <Widget>[];
    var itemIndex = 0;
    // The system colours: blue, label, and the grey of a disabled entry.
    final isDark = ThemeHelper.isDark(context);
    final primary = isDark ? const Color(0xFF0A84FF) : const Color(0xFF007AFF);
    final label = isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    const inactive = Color(0xFF999999);
    const separator = Color(0x493C3C43);

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final isLast = i == items.length - 1;

      if (item is CNPopupMenuItem) {
        // Captured per item: a closure over the shared counter would report
        // the final count for every item.
        final int selectedIndex = itemIndex;
        widgets.add(
          Semantics(
            button: true,
            enabled: item.enabled,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: item.enabled ? () => onSelected(selectedIndex) : null,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      if (item.icon != null) ...[
                        CNIcon(
                          symbol: item.icon,
                          size: item.icon!.size,
                          color:
                              item.iconColor ??
                              item.icon!.color ??
                              (item.enabled ? primary : inactive),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (item.customIcon != null) ...[
                        Icon(
                          item.customIcon,
                          size: 20,
                          color:
                              item.iconColor ??
                              (item.enabled ? primary : inactive),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (item.checked) ...[
                        CNIcon(
                          symbol: const CNSymbol('checkmark'),
                          size: 16,
                          color: primary,
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            decoration: TextDecoration.none,
                            color: item.enabled ? label : inactive,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        if (!isLast) {
          widgets.add(
            const SizedBox(
              height: 1,
              child: Center(
                child: ColoredBox(
                  color: Color(0x803C3C43),
                  child: SizedBox(height: 0.5, width: double.infinity),
                ),
              ),
            ),
          );
        }
        itemIndex++;
      } else if (item is CNPopupMenuDivider) {
        widgets.add(
          const SizedBox(
            height: 8,
            child: Center(
              child: ColoredBox(
                color: separator,
                child: SizedBox(height: 1, width: double.infinity),
              ),
            ),
          ),
        );
      }
    }

    return widgets;
  }
}
