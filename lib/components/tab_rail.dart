import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../channel/params.dart';
import '../style/sf_symbol.dart';
import '../utils/icon_renderer.dart';
import '../utils/modal_hide_mixin.dart';
import '../utils/platform_guard.dart';
import '../utils/theme_helper.dart';
import 'sidebar.dart';
import 'tab_bar.dart' show CNTabBarItem;

/// How [CNTabRail] draws its items.
enum CNTabRailStyle {
  /// Icons stacked in a vertical Liquid Glass capsule — the look of the iOS
  /// 27.1 system vertical tab bar. As on that bar, press and slide to change
  /// tabs: the highlight follows the finger, and the tab under it is selected
  /// on release.
  rail,

  /// Icon-and-label rows in a glass panel, for wide screens such as the open
  /// inner display of iPhone Duo.
  sidebar,
}

/// A vertical tab bar for the side of the screen.
///
/// On iPhone Duo the system moves tab bars to a vertical bar on one edge — on
/// the outer display, and in landscape on the inner display — but only the
/// tab bars of system containers. [CNTabBar] is a standalone bar, so it stays
/// horizontal; this widget is its vertical counterpart and takes the same
/// [CNTabBarItem]s. [CNTabScaffold] switches between the two automatically.
///
/// Native Liquid Glass on iOS. On macOS it is a native sidebar list, a
/// [CNSidebar]: the [CNTabRailStyle.sidebar] style shows each tab's icon
/// and label as a sidebar row, the [CNTabRailStyle.rail] style only the
/// icons (the label is the tooltip and the VoiceOver label). Throws
/// [UnsupportedError] on any platform but iOS and macOS.
class CNTabRail extends StatefulWidget {
  /// Creates a vertical tab rail.
  const CNTabRail({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.style = CNTabRailStyle.rail,
    this.tint,
    this.autoHideOnPageTransition = true,
    this.autoHideOnModal = true,
  });

  /// The tabs. SF Symbols (`icon` / `activeIcon`), custom icons, image assets
  /// (`imageAsset` / `activeImageAsset`, SVG or raster) and badges are
  /// supported. As in the system tab bar, icons are tinted and drawn at a
  /// fixed size.
  final List<CNTabBarItem> items;

  /// The selected tab.
  final int currentIndex;

  /// Called with the index of a tapped tab, including the selected one.
  final ValueChanged<int> onTap;

  /// Rail or sidebar.
  final CNTabRailStyle style;

  /// Colour of the selected tab. Null keeps the system accent colour.
  final Color? tint;

  /// When true (default), the native rail is not drawn while its page is
  /// pushed over, popped back to, or covered by another page, as
  /// `CNTabBar.autoHideOnPageTransition` does (#146). Its platform view
  /// stays alive, so it is there again at once, but it draws nothing over
  /// the incoming page and takes no touches meanwhile. Off, its glass is
  /// clipped to its own box during the transition instead.
  final bool autoHideOnPageTransition;

  /// When true (default), the rail's platform view is removed while a modal
  /// (a dialog, popup or sheet) covers it, and created again when it closes,
  /// as the other glass widgets do (#146, Issue #53). Off, the rail stays
  /// and its glass is clipped to its own box while the modal is up. Needs
  /// `CNTabBarRouteObserver()` in the navigator's `navigatorObservers`.
  final bool autoHideOnModal;

  /// Width of the [CNTabRailStyle.rail] style.
  static const double railWidth = 54;

  /// Width of the [CNTabRailStyle.sidebar] style.
  static const double sidebarWidth = 248;

  /// Height of the [CNTabRailStyle.rail] style with [count] items.
  static double railHeight(int count) =>
      count <= 0 ? 0 : count * 44 + (count - 1) * 4 + 10;

  @override
  State<CNTabRail> createState() => _CNTabRailState();
}

class _CNTabRailState extends State<CNTabRail>
    with ModalHideMixin<CNTabRail>, HaloContainmentMixin<CNTabRail> {
  @override
  bool get autoHideOnModal => widget.autoHideOnModal;

  @override
  MethodChannel? get platformViewChannel => _channel;

  /// The host route's secondary animation: running while a page is pushed
  /// over the rail's page or popped back to it, and complete while one
  /// covers it.
  Animation<double>? _secondaryRouteAnim;
  bool _coveredByPage = false;

  MethodChannel? _channel;
  Map<String, Object?>? _creationParams;
  int _generation = 0;

  int? _lastIndex;
  Map<String, Object?>? _lastItems;
  Map<String, Object?>? _lastStyle;

  bool get _useNative =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_useNative && _creationParams == null) _prepare();
    _attachSecondaryRouteAnim();
    _syncStyle();
  }

  void _attachSecondaryRouteAnim() {
    final animation = ModalRoute.of(context)?.secondaryAnimation;
    if (identical(animation, _secondaryRouteAnim)) return;
    _secondaryRouteAnim?.removeStatusListener(_onSecondaryRouteStatus);
    _secondaryRouteAnim = animation;
    _secondaryRouteAnim?.addStatusListener(_onSecondaryRouteStatus);
    _onSecondaryRouteStatus(animation?.status ?? AnimationStatus.dismissed);
  }

  void _onSecondaryRouteStatus(AnimationStatus status) {
    final covered = status != AnimationStatus.dismissed;
    if (covered != _coveredByPage && mounted) {
      setState(() => _coveredByPage = covered);
    }
  }

  @override
  void didUpdateWidget(covariant CNTabRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_useNative) return;
    if (_channel == null) {
      // Still preparing: restart so the view is created with the new items.
      if (!listEquals(oldWidget.items, widget.items)) _prepare();
      return;
    }
    if (widget.currentIndex != _lastIndex) {
      _lastIndex = widget.currentIndex;
      _invoke('setSelectedIndex', <String, Object?>{
        'index': widget.currentIndex,
      });
    }
    if (!listEquals(oldWidget.items, widget.items)) {
      _encodeItems().then((items) {
        if (!mounted || mapEquals(items, _lastItems)) return;
        _lastItems = items;
        _invoke('setItems', items);
      });
    }
    _syncStyle();
  }

  @override
  void dispose() {
    _secondaryRouteAnim?.removeStatusListener(_onSecondaryRouteStatus);
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  Map<String, Object?> _style() => <String, Object?>{
    'tint': resolveColorToArgb(widget.tint, context),
    'isDark': ThemeHelper.isDark(context),
    'style': widget.style.name,
  };

  void _syncStyle() {
    if (_channel == null) return;
    final style = _style();
    if (mapEquals(style, _lastStyle)) return;
    _lastStyle = style;
    _invoke('setStyle', style);
  }

  Future<void> _prepare() async {
    final generation = ++_generation;
    final items = await _encodeItems();
    if (!mounted || generation != _generation) return;
    setState(() {
      _lastItems = items;
      _lastIndex = widget.currentIndex;
      _creationParams = <String, Object?>{
        ...items,
        ..._style(),
        'selectedIndex': widget.currentIndex,
      };
    });
  }

  Future<Map<String, Object?>> _encodeItems() async {
    Future<Uint8List?> render(IconData? data) =>
        data == null ? Future<Uint8List?>.value() : iconDataToImageBytes(data);
    Future<String> path(CNImageAsset? asset) => asset == null
        ? Future<String>.value('')
        : resolveAssetPathForPixelRatio(asset.assetPath);
    String format(CNImageAsset? asset, String resolvedPath) => asset == null
        ? ''
        : asset.imageFormat ??
              detectImageFormat(resolvedPath, asset.imageData) ??
              '';

    // Priority, as in CNTabBar: imageAsset > customIcon > icon. An image
    // asset is used for both states unless activeImageAsset or
    // activeCustomIcon is given.
    final icons = await Future.wait(
      widget.items.map(
        (e) => render(e.imageAsset == null ? e.customIcon : null),
      ),
    );
    final activeIcons = await Future.wait(
      widget.items.map(
        (e) => render(
          e.activeImageAsset != null
              ? null
              : e.activeCustomIcon ??
                    (e.imageAsset == null ? e.customIcon : null),
        ),
      ),
    );
    final assetPaths = await Future.wait(
      widget.items.map((e) => path(e.imageAsset)),
    );
    final activeAssetPaths = await Future.wait(
      widget.items.map((e) => path(e.activeImageAsset)),
    );
    return <String, Object?>{
      'labels': widget.items.map((e) => e.label ?? '').toList(),
      'sfSymbols': widget.items.map((e) => e.icon?.name ?? '').toList(),
      'activeSfSymbols': widget.items
          .map((e) => e.activeIcon?.name ?? e.icon?.name ?? '')
          .toList(),
      'badges': widget.items.map((e) => e.badge ?? '').toList(),
      'customIconBytes': icons,
      'activeCustomIconBytes': activeIcons,
      'imageAssetPaths': assetPaths,
      'activeImageAssetPaths': activeAssetPaths,
      'imageAssetData': widget.items
          .map((e) => e.imageAsset?.imageData)
          .toList(),
      'activeImageAssetData': widget.items
          .map((e) => e.activeImageAsset?.imageData)
          .toList(),
      'imageAssetFormats': [
        for (var i = 0; i < widget.items.length; i++)
          format(widget.items[i].imageAsset, assetPaths[i]),
      ],
      'activeImageAssetFormats': [
        for (var i = 0; i < widget.items.length; i++)
          format(widget.items[i].activeImageAsset, activeAssetPaths[i]),
      ],
    };
  }

  Future<void> _invoke(String method, Object? args) async {
    try {
      await _channel?.invokeMethod<void>(method, args);
    } on MissingPluginException {
      // The view is being recreated.
    } on PlatformException {
      // Same.
    }
  }

  void _onCreated(int id) {
    final channel = MethodChannel('CNTabRail_$id');
    _channel = channel;
    resetHaloContainment();
    _lastStyle = _style();
    channel.setMethodCallHandler((call) async {
      if (call.method == 'valueChanged') {
        final index = ((call.arguments as Map?)?['index'] as num?)?.toInt();
        if (index != null) {
          _lastIndex = index;
          widget.onTap(index);
        }
      }
    });
    // Covers an index change that landed while the view was being created.
    if (_lastIndex != widget.currentIndex) {
      _lastIndex = widget.currentIndex;
      _invoke('setSelectedIndex', <String, Object?>{
        'index': widget.currentIndex,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    requireApplePlatform('CNTabRail');
    final rail = widget.style == CNTabRailStyle.rail;
    final width = rail ? CNTabRail.railWidth : CNTabRail.sidebarWidth;
    final height = rail ? CNTabRail.railHeight(widget.items.length) : null;

    if (!_useNative) {
      return SizedBox(width: width, height: height, child: _macSidebar(rail));
    }
    final params = _creationParams;
    if (params == null) return SizedBox(width: width, height: height);
    // A modal over the rail removes its platform view (#146, Issue #53).
    final hidden = maybeHiddenPlaceholder(width: width, height: height);
    if (hidden != null) return hidden;
    final platformView = UiKitView(
      viewType: 'CNTabRail',
      creationParams: params,
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: _onCreated,
      gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
        // Same as CNTabBar (Issue #62): claim every pointer so the rail
        // gets its taps even under an ancestor's recognizer.
        Factory<EagerGestureRecognizer>(() => EagerGestureRecognizer()),
      },
    );
    return SizedBox(
      width: width,
      height: height,
      // While a page is pushed over the rail's page, popped back or covers
      // it, the platform view is not drawn and takes no touches (#146). The
      // IndexedStack keeps it alive, so it isn't created again afterwards
      // (as CNTabBar does, Issue #35).
      child: widget.autoHideOnPageTransition
          ? IndexedStack(
              index: _coveredByPage ? 0 : 1,
              sizing: StackFit.expand,
              children: <Widget>[const SizedBox.shrink(), platformView],
            )
          : platformView,
    );
  }

  /// macOS: the tabs as the rows of a native sidebar, or only their icons
  /// in the rail style.
  Widget _macSidebar(bool rail) {
    return CNSidebar(
      sections: <CNSidebarSection>[
        CNSidebarSection(
          items: <CNSidebarItem>[
            for (final item in widget.items)
              CNSidebarItem(
                title: item.label ?? '',
                sfSymbol: item.icon,
                activeSfSymbol: item.activeIcon,
                customIcon: item.customIcon,
                activeCustomIcon: item.activeCustomIcon,
                imageAsset: item.imageAsset,
                activeImageAsset: item.activeImageAsset,
                badge: item.badge,
              ),
          ],
        ),
      ],
      selectedIndex: widget.currentIndex,
      onSelected: widget.onTap,
      tint: widget.tint,
      iconsOnly: rail,
    );
  }
}
