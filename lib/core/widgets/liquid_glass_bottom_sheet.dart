import 'dart:ui';
import 'package:flutter/material.dart';

/// Tracks active bottom popup morph progress (0.0 = resting, 1.0 = open)
/// so [ObcrewBottomNav] can animate in sync when a popup emerges from it.
final ValueNotifier<double> obcrewNavMorphProgress = ValueNotifier<double>(0.0);

/// Drop-in replacement for [showModalBottomSheet] that presents a frosted
/// glass sheet emerging from the floating bottom navbar with a liquid morph.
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
  return Navigator.of(context, rootNavigator: useRootNavigator).push<T>(
    _LiquidGlassSheetRoute<T>(
      builder: builder,
      isScrollControlled: isScrollControlled,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      constraints: constraints,
    ),
  );
}

class _LiquidGlassSheetRoute<T> extends PopupRoute<T> {
  final WidgetBuilder builder;
  final bool isScrollControlled;
  final bool isDismissible;
  final bool enableDrag;
  final BoxConstraints? constraints;

  _LiquidGlassSheetRoute({
    required this.builder,
    required this.isScrollControlled,
    required this.isDismissible,
    required this.enableDrag,
    this.constraints,
  });

  @override
  Color? get barrierColor => const Color(0xFF101817).withValues(alpha: 0.34);

  @override
  bool get barrierDismissible => isDismissible;

  @override
  String? get barrierLabel => 'Dismiss';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 380);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 280);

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
  final BoxConstraints? constraints;
  final VoidCallback onDismiss;
  final Widget child;

  const _LiquidGlassSheetContainer({
    required this.animation,
    required this.isScrollControlled,
    required this.enableDrag,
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
    final maxH = widget.isScrollControlled
        ? media.size.height * 0.92
        : media.size.height * 0.64;

    return Align(
      alignment: Alignment.bottomCenter,
      child: AnimatedBuilder(
        animation: widget.animation,
        builder: (context, child) {
          final t = widget.animation.value;
          final isReversing =
              widget.animation.status == AnimationStatus.reverse;
          final curvedY = (isReversing
                  ? Curves.easeInCubic.transform(t)
                  : Curves.easeOutCubic.transform(t))
              .clamp(0.0, 1.0);
          final curvedX = (isReversing
                  ? Curves.easeInCubic.transform(t)
                  : Curves.easeOutBack.transform(t))
              .clamp(0.0, 1.06);

          final scaleX = 0.86 + (0.14 * curvedX);
          final scaleY = 0.22 + (0.78 * curvedY);
          final slideDy = (1.0 - curvedY) * 64.0 + _dragOffset;
          final opacity = (t * 1.6).clamp(0.0, 1.0);

          return Opacity(
            opacity: opacity,
            child: Transform.translate(
              offset: Offset(0, slideDy),
              child: Transform.scale(
                scaleX: scaleX,
                scaleY: scaleY,
                alignment: Alignment.bottomCenter,
                child: child,
              ),
            ),
          );
        },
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
            child: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2A2720).withValues(alpha: 0.18),
                    blurRadius: 28,
                    offset: const Offset(0, -6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.90),
                          const Color(0xFFD0DDD4).withValues(alpha: 0.80),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.85),
                        width: 1.2,
                      ),
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: widget.child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
