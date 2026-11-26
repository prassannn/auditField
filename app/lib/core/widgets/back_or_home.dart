import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// A back arrow that never dead-ends. Normally it goes back; but when the
/// screen was opened DIRECTLY (restored after an app update, or from a
/// shared web link) there is nothing to go back to, so it goes to
/// [fallback] instead. (Found on a real phone: the arrow did nothing.)
class BackOrHome extends StatelessWidget {
  const BackOrHome({super.key, required this.fallback});

  final String fallback;

  static void go(BuildContext context, String fallback) =>
      context.canPop() ? context.pop() : context.go(fallback);

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Back',
    icon: const BackButtonIcon(),
    onPressed: () => go(context, fallback),
  );
}

/// Makes the phone's own back key behave the same way.
class BackKeyToHome extends StatelessWidget {
  const BackKeyToHome({super.key, required this.fallback, required this.child});

  final String fallback;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: context.canPop(),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) context.go(fallback);
    },
    child: child,
  );
}
