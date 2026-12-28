import 'package:flutter/widgets.dart';

/// Whether the system is in dark mode.
bool _isDark(BuildContext context) =>
    MediaQuery.platformBrightnessOf(context) == Brightness.dark;

/// The page background for the current system brightness.
Color demoBackground(BuildContext context) =>
    _isDark(context) ? const Color(0xFF000000) : const Color(0xFFFFFFFF);

/// The text colour for the current system brightness.
Color demoForeground(BuildContext context) =>
    _isDark(context) ? const Color(0xFFFFFFFF) : const Color(0xFF000000);

/// The colour of secondary text and disabled rows.
Color demoSecondary(BuildContext context) =>
    demoForeground(context).withValues(alpha: 0.45);

/// The accent colour the demos use for a configured variant.
const Color demoAccent = Color(0xFFFF9500);

/// The page frame shared by every demo: a title row with a back control
/// over a scrolling body.
class DemoPage extends StatelessWidget {
  /// Creates a page titled [title] that scrolls [children], or shows
  /// [body] in their place.
  const DemoPage({
    super.key,
    required this.title,
    this.children = const <Widget>[],
    this.body,
    this.showBack = true,
  });

  /// The name shown in the title row.
  final String title;

  /// The demo's widgets, top to bottom, in a scrolling column.
  final List<Widget> children;

  /// Replaces the scrolling column, for a demo that lays out the whole
  /// page itself. It handles the bottom safe area on its own.
  final Widget? body;

  /// Whether the title row has a back control.
  final bool showBack;

  /// Builds the title row.
  Widget _buildTitleRow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          if (showBack)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).maybePop(),
              child: const Padding(
                padding: EdgeInsets.only(right: 16),
                child: Text('‹ Back'),
              ),
            ),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the scrolling column of [children].
  Widget _buildScrollingBody() {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final child in children)
              Padding(padding: const EdgeInsets.only(bottom: 12), child: child),
          ],
        ),
      ),
    );
  }

  /// Builds the widget.
  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: demoBackground(context),
      child: DefaultTextStyle(
        style: TextStyle(fontSize: 16, color: demoForeground(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SafeArea(bottom: false, child: _buildTitleRow(context)),
            Expanded(
              child: body == null
                  ? _buildScrollingBody()
                  : SafeArea(top: false, bottom: false, child: body!),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small caption above a part of a demo.
class DemoLabel extends StatelessWidget {
  /// Creates a caption showing [text].
  const DemoLabel(this.text, {super.key});

  /// The caption.
  final String text;

  /// Builds the widget.
  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(fontSize: 13, color: demoSecondary(context)),
    );
  }
}
