import 'dart:ui';
import 'package:flutter/material.dart';

/// Inherited scope placed around [MainShellScreen]'s tab body so
/// [showLiquidGlassBottomSheet] knows whether the floating [ObcrewBottomNav]
/// is visible on screen and positions the iOS-style floating card above it.
class ObcrewNavScope extends InheritedWidget {
  final bool hasBottomNav;

  const ObcrewNavScope({
    super.key,
    required this.hasBottomNav,
    required super.child,
  });

  static bool of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ObcrewNavScope>();
    return scope?.hasBottomNav ?? false;
  }

  @override
  bool updateShouldNotify(ObcrewNavScope oldWidget) =>
      hasBottomNav != oldWidget.hasBottomNav;
}

/// Tracks active bottom popup morph progress (0.0 = resting, 1.0 = open)
/// so [ObcrewBottomNav] can animate in sync when a popup emerges from it.
final ValueNotifier<double> obcrewNavMorphProgress = ValueNotifier<double>(0.0);

/// Drop-in replacement for [showModalBottomSheet] that presents an iOS-style
/// floating frosted glass card emerging smoothly from the bottom navbar.
Future<T?> showLiquidGlassBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool isDismissible = true,
  bool enableDrag = true,
  bool useRootNavigator = false,
  Color? backgroundColor,
  ShapeBorder? shape,
  BoxConstraints? constraints,
}) {
  final hasBottomNav = ObcrewNavScope.of(context);
  return Navigator.of(context, rootNavigator: useRootNavigator).push<T>(
    _LiquidGlassSheetRoute<T>(
      builder: builder,
      isScrollControlled: isScrollControlled,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      hasBottomNav: hasBottomNav,
      constraints: constraints,
    ),
  );
}

class _LiquidGlassSheetRoute<T> extends PopupRoute<T> {
  final WidgetBuilder builder;
  final bool isScrollControlled;
  final bool isDismissible;
  final bool enableDrag;
  final bool hasBottomNav;
  final BoxConstraints? constraints;

  _LiquidGlassSheetRoute({
    required this.builder,
    required this.isScrollControlled,
    required this.isDismissible,
    required this.enableDrag,
    required this.hasBottomNav,
    this.constraints,
  });

  @override
  Color? get barrierColor => const Color(0xFF263431).withValues(alpha: 0.14);

  @override
  bool get barrierDismissible => isDismissible;

  @override
  String? get barrierLabel => 'Dismiss';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 340);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 250);

  void _syncNavMorph() {
    final v = animation?.value ?? 0.0;
    if (obcrewNavMorphProgress.value != v) {
      obcrewNavMorphProgress.value = v;
    }
  }

  @override
  AnimationController createAnimationController() {
    final ctrl = super.createAnimationController();
    ctrl.addListener(_syncNavMorph);
    return ctrl;
  }

  @override
  void dispose() {
    controller?.removeListener(_syncNavMorph);
    if (obcrewNavMorphProgress.value != 0.0) {
      obcrewNavMorphProgress.value = 0.0;
    }
    super.dispose();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return _LiquidGlassSheetContainer(
      animation: animation,
      isScrollControlled: isScrollControlled,
      enableDrag: enableDrag,
      hasBottomNav: hasBottomNav,
      constraints: constraints,
      onDismiss: () {
        if (isCurrent) {
          Navigator.of(context).maybePop();
        }
      },
      child: builder(context),
    );
  }
}

class _LiquidGlassSheetContainer extends StatefulWidget {
  final Animation<double> animation;
  final bool isScrollControlled;
  final bool enableDrag;
  final bool hasBottomNav;
  final BoxConstraints? constraints;
  final VoidCallback onDismiss;
  final Widget child;

  const _LiquidGlassSheetContainer({
    required this.animation,
    required this.isScrollControlled,
    required this.enableDrag,
    required this.hasBottomNav,
    required this.onDismiss,
    required this.child,
    this.constraints,
  });

  @override
  State<_LiquidGlassSheetContainer> createState() =>
      _LiquidGlassSheetContainerState();
}

class _LiquidGlassSheetContainerState extends State<_LiquidGlassSheetContainer>
    with SingleTickerProviderStateMixin {
  double _dragOffset = 0.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboardInset = media.viewInsets.bottom;
    final bottomMargin = keyboardInset > 0
        ? keyboardInset + 10.0
        : media.padding.bottom + 10.0;
    final availableHeight =
        (media.size.height - bottomMargin - media.padding.top - 16.0)
            .clamp(240.0, media.size.height * 0.90);
    final maxH = widget.isScrollControlled
        ? availableHeight
        : (availableHeight * 0.74).clamp(240.0, availableHeight);

    return Align(
      alignment: Alignment.bottomCenter,
      child: AnimatedBuilder(
        animation: widget.animation,
        builder: (context, child) {
          final t = widget.animation.value.clamp(0.0, 1.0);
          final isReversing =
              widget.animation.status == AnimationStatus.reverse;
          final curved = (isReversing
                  ? Curves.easeInCubic.transform(t)
                  : const Cubic(0.22, 1.0, 0.36, 1.0).transform(t))
              .clamp(0.0, 1.0);

          final shellOpacity = widget.hasBottomNav
              ? (t * 4.5).clamp(0.0, 1.0)
              : (t * 2.8).clamp(0.0, 1.0);
          final horizontalPad =
              widget.hasBottomNav ? 14.0 - (2.0 * curved) : 12.0;
          final contentOpacity = ((curved - 0.16) / 0.84).clamp(0.0, 1.0);
          final contentSlideY = (1.0 - contentOpacity) * 10.0;

          return Opacity(
            opacity: shellOpacity,
            child: Transform.translate(
              offset: Offset(0, _dragOffset),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPad,
                  0,
                  horizontalPad,
                  bottomMargin,
                ),
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onVerticalDragUpdate: widget.enableDrag
                      ? (details) {
                          final next = _dragOffset + details.delta.dy;
                          setState(() {
                            _dragOffset = next < 0 ? 0 : next;
                          });
                        }
                      : null,
                  onVerticalDragEnd: widget.enableDrag
                      ? (details) {
                          final velocity = details.primaryVelocity ?? 0;
                          if (_dragOffset > 90 || velocity > 550) {
                            widget.onDismiss();
                          } else {
                            setState(() => _dragOffset = 0.0);
                          }
                        }
                      : null,
                  child: ConstrainedBox(
                    constraints: widget.constraints ??
                        BoxConstraints(
                          maxHeight: maxH,
                          minWidth: double.infinity,
                        ),
                    child: ClipRRect(
                      clipper: widget.hasBottomNav
                          ? _NavbarMorphRRectClipper(
                              progress: curved,
                              startHeight: 66.0,
                              radius: 28.0,
                            )
                          : null,
                      borderRadius: BorderRadius.circular(28),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              stops: const [0.0, 0.5, 1.0],
                              colors: [
                                Colors.white.withValues(alpha: 0.86),
                                Colors.white.withValues(alpha: 0.72),
                                const Color(0xFFEAF2EF)
                                    .withValues(alpha: 0.80),
                              ],
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.94),
                              width: 1.3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF2A2720)
                                    .withValues(alpha: 0.12),
                                blurRadius: 22,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Opacity(
                            opacity: contentOpacity,
                            child: Transform.translate(
                              offset: Offset(0, contentSlideY),
                              child: child,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
        child: RepaintBoundary(
          child: Material(
            type: MaterialType.transparency,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _NavbarMorphRRectClipper extends CustomClipper<RRect> {
  final double progress;
  final double startHeight;
  final double radius;

  _NavbarMorphRRectClipper({
    required this.progress,
    this.startHeight = 66.0,
    this.radius = 28.0,
  });

  @override
  RRect getClip(Size size) {
    final minH = size.height < startHeight ? size.height : startHeight;
    final currentHeight = minH + (size.height - minH) * progress;
    final top = (size.height - currentHeight).clamp(0.0, size.height);
    return RRect.fromLTRBR(
      0,
      top,
      size.width,
      size.height,
      Radius.circular(radius),
    );
  }

  @override
  bool shouldReclip(_NavbarMorphRRectClipper oldClipper) =>
      oldClipper.progress != progress;
}
