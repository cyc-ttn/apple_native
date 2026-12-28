import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNToast]: a default toast, a styled one at the top with an
/// icon, and a loading toast that is dismissed from code.
class ToastDemo extends StatefulWidget {
  /// Creates the demo.
  const ToastDemo({super.key});

  /// Creates the demo's state.
  @override
  State<ToastDemo> createState() => _ToastDemoState();
}

/// Holds the handle of the loading toast and the last toast shown.
class _ToastDemoState extends State<ToastDemo> {
  /// The loading toast, while one is up.
  CNLoadingToastHandle? _loading;

  /// The toast last asked for.
  String _last = 'no toast shown yet';

  /// Shows the default toast.
  void _showPlain() {
    CNToast.show(context: context, message: 'Settings saved');
    setState(() => _last = 'show');
  }

  /// Shows a success toast at the top, for longer.
  void _showSuccess() {
    CNToast.success(
      context: context,
      message: 'Profile updated',
      position: CNToastPosition.top,
      duration: CNToastDuration.long,
    );
    setState(() => _last = 'success, top, long');
  }

  /// Shows a toast with an icon at the bottom.
  void _showIcon() {
    CNToast.show(
      context: context,
      message: 'Copied',
      icon: const CNIcon(symbol: CNSymbol('doc.on.clipboard.fill'), size: 18),
      position: CNToastPosition.bottom,
    );
    setState(() => _last = 'show with an icon, bottom');
  }

  /// Shows the loading toast, or dismisses the one that is up.
  void _toggleLoading() {
    final loading = _loading;
    if (loading != null) {
      loading.dismiss();
    }
    setState(() {
      _loading = loading == null ? CNToast.loading(context: context) : null;
      _last = loading == null ? 'loading' : 'loading dismissed';
    });
  }

  /// Dismisses the loading toast and drops the queued ones when the page
  /// is popped.
  @override
  void dispose() {
    _loading?.dismiss();
    CNToast.clear();
    super.dispose();
  }

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNToast',
      children: [
        const DemoLabel('Default'),
        CNButton(label: 'Show toast', onPressed: _showPlain),
        const DemoLabel('Success style, at the top, long'),
        CNButton(label: 'Show success', onPressed: _showSuccess),
        const DemoLabel('With an icon, at the bottom'),
        CNButton(label: 'Show with icon', onPressed: _showIcon),
        const DemoLabel('Loading, until dismissed'),
        CNButton(
          label: _loading == null ? 'Show loading' : 'Dismiss loading',
          onPressed: _toggleLoading,
        ),
        Text('last: $_last'),
      ],
    );
  }
}
