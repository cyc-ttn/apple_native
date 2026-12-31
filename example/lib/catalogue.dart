import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'demo_page.dart';
import 'demos/action_sheet.dart';
import 'demos/alert.dart';
import 'demos/button.dart';
import 'demos/color_well.dart';
import 'demos/context_menu.dart';
import 'demos/date_picker.dart';
import 'demos/floating_island.dart';
import 'demos/foldable.dart';
import 'demos/gauge.dart';
import 'demos/glass_button_group.dart';
import 'demos/glass_card.dart';
import 'demos/icon.dart';
import 'demos/liquid_glass_container.dart';
import 'demos/native_sheet.dart';
import 'demos/native_tab_bar.dart';
import 'demos/page_control.dart';
import 'demos/pop_up_button.dart';
import 'demos/popover.dart';
import 'demos/popup_gesture.dart';
import 'demos/popup_menu_button.dart';
import 'demos/progress_indicator.dart';
import 'demos/scroll_edge_effect.dart';
import 'demos/search_bar.dart';
import 'demos/text_view.dart';
import 'demos/search_scaffold.dart';
import 'demos/segmented_control.dart';
import 'demos/sidebar.dart';
import 'demos/slider.dart';
import 'demos/stepper.dart';
import 'demos/switch.dart';
import 'demos/tab_bar.dart';
import 'demos/tab_rail.dart';
import 'demos/tab_scaffold.dart';
import 'demos/toast.dart';
import 'demos/toolbar.dart';

/// One row of the [Catalogue]: a component and the page that demos it.
class DemoEntry {
  /// Creates an entry for the component [name].
  const DemoEntry(this.name, this.builder, {this.macOS = true});

  /// The component's name, as exported by the package.
  final String name;

  /// Builds the demo page.
  final WidgetBuilder builder;

  /// Whether the component works on macOS. Every component works on iOS.
  final bool macOS;

  /// The platforms the component supports, as shown in the row.
  String get platforms => macOS ? 'iOS, macOS' : 'iOS only';

  /// Whether the component works on the platform the app is running on.
  bool get isSupported => switch (defaultTargetPlatform) {
    TargetPlatform.iOS => true,
    TargetPlatform.macOS => macOS,
    _ => false,
  };
}

/// Every demo, in the order the catalogue lists them.
final List<DemoEntry> demoEntries = <DemoEntry>[
  DemoEntry('CNButton', (_) => const ButtonDemo()),
  DemoEntry('CNIcon', (_) => const IconDemo()),
  DemoEntry('CNSwitch', (_) => const SwitchDemo()),
  DemoEntry('CNSlider', (_) => const SliderDemo()),
  DemoEntry('CNStepper', (_) => const StepperDemo()),
  DemoEntry('CNSegmentedControl', (_) => const SegmentedControlDemo()),
  DemoEntry('CNProgressIndicator', (_) => const ProgressIndicatorDemo()),
  DemoEntry('CNGauge', (_) => const GaugeDemo()),
  DemoEntry('CNDatePicker', (_) => const DatePickerDemo()),
  DemoEntry('CNColorWell', (_) => const ColorWellDemo()),
  DemoEntry('CNPopupMenuButton', (_) => const PopupMenuButtonDemo()),
  DemoEntry('CNPopUpButton', (_) => const PopUpButtonDemo()),
  DemoEntry('CNPopupGesture', (_) => const PopupGestureDemo()),
  DemoEntry('CNContextMenu', (_) => const ContextMenuDemo()),
  DemoEntry('CNSearchBar', (_) => const SearchBarDemo()),
  DemoEntry('CNTextView', (_) => const TextViewDemo(), macOS: false),
  DemoEntry('CNPageControl', (_) => const PageControlDemo(), macOS: false),
  DemoEntry('CNAlert', (_) => const AlertDemo()),
  DemoEntry('CNActionSheet', (_) => const ActionSheetDemo()),
  DemoEntry('CNPopover', (_) => const PopoverDemo()),
  DemoEntry('CNNativeSheet', (_) => const NativeSheetDemo()),
  DemoEntry('CNToast', (_) => const ToastDemo()),
  DemoEntry('CNGlassButtonGroup', (_) => const GlassButtonGroupDemo()),
  DemoEntry('LiquidGlassContainer', (_) => const LiquidGlassContainerDemo()),
  DemoEntry('CNGlassCard', (_) => const GlassCardDemo()),
  DemoEntry(
    'CNFloatingIsland',
    (_) => const FloatingIslandDemo(),
    macOS: false,
  ),
  DemoEntry('CNToolbar', (_) => const ToolbarDemo()),
  DemoEntry('CNSidebar', (_) => const SidebarDemo()),
  DemoEntry('CNTabBar', (_) => const TabBarDemo()),
  DemoEntry('CNTabRail', (_) => const TabRailDemo()),
  DemoEntry('CNTabScaffold', (_) => const TabScaffoldDemo()),
  DemoEntry('CNTabBarNative', (_) => const NativeTabBarDemo()),
  DemoEntry('CNSearchScaffold', (_) => const SearchScaffoldDemo()),
  DemoEntry(
    'CNScrollEdgeEffect',
    (_) => const ScrollEdgeEffectDemo(),
    macOS: false,
  ),
  DemoEntry('CNFoldable', (_) => const FoldableDemo()),
];

/// The home page: a scrolling list of every demo.
class Catalogue extends StatelessWidget {
  /// Creates the catalogue.
  const Catalogue({super.key});

  /// Pushes the demo page of [entry].
  void _open(BuildContext context, DemoEntry entry) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (context, _, _) => entry.builder(context),
      ),
    );
  }

  /// Builds the row of [entry], greyed out and inert when the running
  /// platform does not support the component.
  Widget _buildRow(BuildContext context, DemoEntry entry) {
    final supported = entry.isSupported;
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              entry.name,
              style: supported
                  ? null
                  : TextStyle(color: demoSecondary(context)),
            ),
          ),
          DemoLabel(entry.platforms),
        ],
      ),
    );
    if (!supported) return row;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _open(context, entry),
      child: row,
    );
  }

  /// Builds the widget.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'apple_native',
      showBack: false,
      body: ListView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + 24,
        ),
        children: [for (final entry in demoEntries) _buildRow(context, entry)],
      ),
    );
  }
}
