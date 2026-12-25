import 'package:flutter/material.dart';

/// A standard scaffold with an optional [appBar], [body], and [floatingActionButton].
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    required this.body,
    this.appBar,
    this.floatingActionButton,
    this.onTapBackground,
    super.key,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final FloatingActionButton? floatingActionButton;
  final VoidCallback? onTapBackground;

  @override
  Widget build(BuildContext context) {
    return Material(
      child: InkWell(
        onTap: onTapBackground,
        child: Scaffold(
          appBar: appBar,
          body: body,
          floatingActionButton: floatingActionButton,
        ),
      ),
    );
  }
}
