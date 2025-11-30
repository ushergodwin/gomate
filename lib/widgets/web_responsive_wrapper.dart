import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class WebResponsiveWrapper extends StatelessWidget {
  final Widget child;
  final bool isAdmin;

  const WebResponsiveWrapper({
    super.key,
    required this.child,
    this.isAdmin = false,
  });

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb || isAdmin) return child;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth > 600 ? 600.0 : constraints.maxWidth;
        return Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            width: width,
            key: ValueKey(width),
            child: child,
          ),
        );
      },
    );
  }
}
