import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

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
  Color? get barrierColor => const Color(0xFF263431).withValues(alpha: 0.10);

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
      builder: builder,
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
  final WidgetBuilder builder;

  const _LiquidGlassSheetContainer({
    required this.animation,
    required this.isScrollControlled,
    required this.enableDrag,
    required this.hasBottomNav,
    required this.onDismiss,
    required this.builder,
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

          final sheetRadius = widget.hasBottomNav
              ? (lerpDouble(28.0, 16.0, curved) ?? 16.0)
              : 15.0;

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
                              startHeight: 64.0,
                              radius: sheetRadius,
                            )
                          : null,
                      borderRadius: BorderRadius.circular(sheetRadius),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: Container(
                          decoration: AppColors.liquidGlassDecoration(
                            radius: sheetRadius,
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
            // Consume bottom viewInsets at the outer sheet container so child
            // forms using MediaQuery.of(ctx).viewInsets.bottom never double-pad
            // above the keyboard and crush their scroll viewport.
            child: MediaQuery.removeViewInsets(
              context: context,
              removeBottom: true,
              child: Builder(builder: widget.builder),
            ),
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
    this.startHeight = 64.0,
    this.radius = 16.0,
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
      oldClipper.progress != progress || oldClipper.radius != radius;
}

/// Anchored Liquid Glass popup menu for inner screens (WITHOUT floating bottom nav).
/// Blooms directly out of the tapped [anchorKey] using [Rect.lerp], automatically
/// opening downward or upward depending on available viewport space.
Future<T?> showAnchoredGlassMenu<T>({
  required BuildContext context,
  required GlobalKey anchorKey,
  required WidgetBuilder builder,
  double width = 260,
  double maxHeight = 320,
}) {
  final renderObject = anchorKey.currentContext?.findRenderObject();
  Rect? sourceRect;
  if (renderObject is RenderBox && renderObject.hasSize) {
    final topLeft = renderObject.localToGlobal(Offset.zero);
    sourceRect = topLeft & renderObject.size;
  }

  return Navigator.of(context).push<T>(
    _AnchoredGlassMenuRoute<T>(
      builder: builder,
      sourceRect: sourceRect,
      width: width,
      maxHeight: maxHeight,
    ),
  );
}

class _AnchoredGlassMenuRoute<T> extends PopupRoute<T> {
  final WidgetBuilder builder;
  final Rect? sourceRect;
  final double width;
  final double maxHeight;

  _AnchoredGlassMenuRoute({
    required this.builder,
    required this.sourceRect,
    required this.width,
    required this.maxHeight,
  });

  @override
  Color? get barrierColor => const Color(0xFF263431).withValues(alpha: 0.10);

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Dismiss';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 280);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 210);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final media = MediaQuery.of(context);
    final screen = media.size;
    final safeTop = media.padding.top + 8.0;
    final safeBottom = screen.height - media.padding.bottom - 12.0;
    final menuWidth = width.clamp(180.0, screen.width - 28.0);
    final menuHeight = maxHeight.clamp(120.0, safeBottom - safeTop);

    final fallbackOrigin = Rect.fromCenter(
      center: Offset(screen.width / 2, screen.height / 2),
      width: 60,
      height: 44,
    );
    final origin = sourceRect ?? fallbackOrigin;

    final spaceBelow = safeBottom - origin.bottom - 6.0;
    final spaceAbove = origin.top - safeTop - 6.0;
    final openDown = spaceBelow >= 180 || spaceBelow >= spaceAbove;

    final targetHeight = openDown
        ? menuHeight.clamp(100.0, spaceBelow.clamp(100.0, menuHeight))
        : menuHeight.clamp(100.0, spaceAbove.clamp(100.0, menuHeight));

    double targetLeft = origin.left;
    if (origin.right > screen.width * 0.55) {
      targetLeft = origin.right - menuWidth;
    }
    targetLeft = targetLeft.clamp(14.0, screen.width - menuWidth - 14.0);

    final targetTop = openDown
        ? (origin.bottom + 6.0).clamp(safeTop, safeBottom - targetHeight)
        : (origin.top - targetHeight - 6.0)
            .clamp(safeTop, safeBottom - targetHeight);

    final targetRect = Rect.fromLTWH(
      targetLeft,
      targetTop,
      menuWidth,
      targetHeight,
    );

    return Stack(
      children: [
        AnimatedBuilder(
          animation: animation,
          builder: (context, child) {
            final t = animation.value.clamp(0.0, 1.0);
            final isReversing = animation.status == AnimationStatus.reverse;
            final curved = (isReversing
                    ? Curves.easeInCubic.transform(t)
                    : const Cubic(0.22, 1.0, 0.36, 1.0).transform(t))
                .clamp(0.0, 1.0);
            final rect = Rect.lerp(origin, targetRect, curved)!;
            final contentOpacity = ((curved - 0.18) / 0.82).clamp(0.0, 1.0);

            return Positioned(
              left: rect.left,
              top: rect.top,
              width: rect.width,
              height: rect.height,
              child: Opacity(
                opacity: (t * 3.2).clamp(0.0, 1.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: Container(
                      decoration: AppColors.liquidGlassDecoration(radius: 14),
                      child: Opacity(
                        opacity: contentOpacity,
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
          child: Material(
            type: MaterialType.transparency,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: builder(context),
            ),
          ),
        ),
      ],
    );
  }
}

/// Reusable selector field that opens an anchored Liquid Glass menu directly
/// from the tapped field instead of a plain Material [DropdownButton].
class AnchoredGlassSelect<T> extends StatefulWidget {
  final T? value;
  final String hint;
  final List<T> items;
  final String Function(T) labelBuilder;
  final ValueChanged<T> onChanged;
  final double height;
  final EdgeInsetsGeometry padding;
  final BoxDecoration? decoration;
  final TextStyle? textStyle;
  final TextStyle? hintStyle;
  final double menuWidth;
  final double menuMaxHeight;

  const AnchoredGlassSelect({
    super.key,
    required this.value,
    required this.hint,
    required this.items,
    required this.labelBuilder,
    required this.onChanged,
    this.height = 48,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
    this.decoration,
    this.textStyle,
    this.hintStyle,
    this.menuWidth = 260,
    this.menuMaxHeight = 280,
  });

  @override
  State<AnchoredGlassSelect<T>> createState() => _AnchoredGlassSelectState<T>();
}

class _AnchoredGlassSelectState<T> extends State<AnchoredGlassSelect<T>> {
  final GlobalKey _anchorKey = GlobalKey();

  Future<void> _openMenu() async {
    if (widget.items.isEmpty) return;
    final box = _anchorKey.currentContext?.findRenderObject();
    final measuredWidth = box is RenderBox && box.hasSize
        ? box.size.width.clamp(180.0, 360.0)
        : widget.menuWidth;
    final chosen = await showAnchoredGlassMenu<T>(
      context: context,
      anchorKey: _anchorKey,
      width: measuredWidth,
      maxHeight: widget.menuMaxHeight,
      builder: (menuCtx) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: widget.items.map((item) {
            final isSel = item == widget.value;
            return ListTile(
              dense: true,
              title: Text(
                widget.labelBuilder(item),
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 13,
                  fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
              trailing: isSel
                  ? const Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: AppColors.brandContrast,
                    )
                  : null,
              onTap: () => Navigator.pop(menuCtx, item),
            );
          }).toList(),
        ),
      ),
    );
    if (chosen != null && mounted) {
      widget.onChanged(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasValue = widget.value != null;
    final displayText =
        hasValue ? widget.labelBuilder(widget.value as T) : widget.hint;

    return GestureDetector(
      key: _anchorKey,
      behavior: HitTestBehavior.opaque,
      onTap: _openMenu,
      child: Container(
        height: widget.height,
        padding: widget.padding,
        decoration:
            widget.decoration ?? AppColors.tactileTileDecoration(radius: 10),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            Expanded(
              child: Text(
                displayText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: hasValue
                    ? (widget.textStyle ??
                        const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ))
                    : (widget.hintStyle ??
                        const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                        )),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
