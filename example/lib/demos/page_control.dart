import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

import '../demo_page.dart';

/// Demo of [CNPageControl] (iOS only): a default control that drives a
/// [PageView], and a controlled one with its own colours.
class PageControlDemo extends StatefulWidget {
  /// Creates the demo.
  const PageControlDemo({super.key});

  /// Creates the demo's state.
  @override
  State<PageControlDemo> createState() => _PageControlDemoState();
}

/// Holds the page view's controller and the controlled page.
class _PageControlDemoState extends State<PageControlDemo> {
  /// The controller the default page control shares with the page view.
  final PageController _pages = PageController();

  /// The page last picked on the default control's dots.
  int? _picked;

  /// The page of the controlled page control.
  int _page = 2;

  /// Disposes the page controller.
  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// Builds the page.
  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'CNPageControl',
      children: [
        const DemoLabel('Default: follows and drives a PageView'),
        SizedBox(
          height: 120,
          child: PageView(
            controller: _pages,
            children: [
              for (var i = 0; i < 4; i++)
                ColoredBox(
                  color: const Color(0x33808080),
                  child: Center(child: Text('Page $i')),
                ),
            ],
          ),
        ),
        CNPageControl(
          numberOfPages: 4,
          controller: _pages,
          onChanged: (page) => setState(() => _picked = page),
        ),
        Text('onChanged: $_picked'),
        const DemoLabel('Controlled, prominent background, coloured'),
        CNPageControl(
          numberOfPages: 5,
          currentPage: _page,
          backgroundStyle: CNPageControlBackgroundStyle.prominent,
          currentPageIndicatorColor: demoAccent,
          onChanged: (page) => setState(() => _page = page),
        ),
        Text('currentPage: $_page'),
      ],
    );
  }
}
