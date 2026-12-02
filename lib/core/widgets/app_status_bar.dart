import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Widget to customize system status bar appearance
/// Wraps child with specified SystemUiOverlayStyle
class AppStatusBar extends StatelessWidget {
  final Widget child;
  final SystemUiOverlayStyle style;

  const AppStatusBar({
    super.key,
    required this.child,
    this.style = const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(value: style, child: child);
  }
}
