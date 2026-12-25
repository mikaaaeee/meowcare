import 'package:material_ui/material_ui.dart';

/// Soft pink gradient with blurry "bubbles" behind every page.
/// The see-through cards and bars sit on top of this, which gives
/// the frosted-glass look.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFE4F1), // blush pink
            Color(0xFFFDF2F8), // almost white pink
            Color(0xFFF3E8FF), // soft lavender
          ],
        ),
      ),
      child: Stack(
        children: [
          // Decorative bubbles (drawn behind the page, never tappable)
          const Positioned(
            top: -80,
            right: -60,
            child: _Bubble(size: 260, color: Color(0xFFF9A8D4)),
          ),
          const Positioned(
            bottom: 120,
            left: -90,
            child: _Bubble(size: 240, color: Color(0xFFD8B4FE)),
          ),
          const Positioned(
            bottom: -70,
            right: -40,
            child: _Bubble(size: 200, color: Color(0xFFFBCFE8)),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // Fades out to the edge, so it looks blurry without a costly blur
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.55),
              color.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gives every page the glass background, while keeping the usual
/// page animation. Without this, pages would show through each other
/// while sliding, because the page backgrounds are see-through.
class GlassPageTransitionsBuilder extends PageTransitionsBuilder {
  const GlassPageTransitionsBuilder();

  static const _inner = ZoomPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _inner.buildTransitions<T>(
      route,
      context,
      animation,
      secondaryAnimation,
      GlassBackground(child: child),
    );
  }
}
