import 'package:flutter/material.dart';

/// StatefulWidget wrapper untuk handle Hero animation dan transitions pada success dialog
/// Menyediakan smooth fade-in, scale, dan Hero animation untuk popup check-in
class AnimatedSuccessDialog extends StatefulWidget {
  final String heroTag;
  final Widget child;

  const AnimatedSuccessDialog({
    super.key,
    required this.heroTag,
    required this.child,
  });

  @override
  State<AnimatedSuccessDialog> createState() => _AnimatedSuccessDialogState();
}

class _AnimatedSuccessDialogState extends State<AnimatedSuccessDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    // Initialize animation controller dengan durasi 400ms
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    // Scale animation dengan curved easing untuk smooth appearance
    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack, // Bounce effect yang subtle
    );

    // Fade animation untuk smooth opacity transition
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    // Start animation setelah widget dibangun
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(scale: _scaleAnimation, child: widget.child),
        );
      },
    );
  }
}

/// Custom page route untuk dialog dengan Hero animation support
class HeroDialogRoute<T> extends PageRoute<T> {
  final WidgetBuilder builder;
  final bool _barrierDismissible;

  HeroDialogRoute({required this.builder, bool barrierDismissible = true})
    : _barrierDismissible = barrierDismissible,
      super(settings: const RouteSettings(), fullscreenDialog: false);

  @override
  bool get opaque => false;

  @override
  bool get barrierDismissible => _barrierDismissible;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);

  @override
  bool get maintainState => true;

  @override
  Color get barrierColor => Colors.black54;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return builder(context);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: child,
    );
  }

  @override
  String get barrierLabel => 'Dismiss';
}
