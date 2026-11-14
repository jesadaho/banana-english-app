import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/map_profile_pin.dart';
import '../../../domain/foundation_path.dart';
import 'foundation_map_icons.dart';
import 'foundation_path_layout.dart';

class FoundationPathNodeButton extends StatefulWidget {
  const FoundationPathNodeButton({
    super.key,
    required this.node,
    required this.visual,
    required this.palette,
    required this.onTap,
    this.isChapterEntry = false,
    this.isChapterBoss = false,
    this.showStartLabel = false,
  });

  final FoundationPathNode node;
  final FoundationMapNodeVisual visual;
  final FoundationChapterPalette palette;
  final VoidCallback onTap;
  final bool isChapterEntry;
  final bool isChapterBoss;
  final bool showStartLabel;

  @override
  State<FoundationPathNodeButton> createState() =>
      _FoundationPathNodeButtonState();
}

class _FoundationPathNodeButtonState extends State<FoundationPathNodeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press;

  FoundationPathNode get node => widget.node;
  FoundationMapNodeVisual get visual => widget.visual;
  FoundationChapterPalette get palette => widget.palette;
  bool get isChapterEntry => widget.isChapterEntry;
  bool get isChapterBoss => widget.isChapterBoss;

  double get _size => FoundationPathLayout.nodeSizeFor(
        node,
        isChapterBoss: isChapterBoss,
      );

  Color get _face {
    if (isChapterEntry) return palette.face;
    switch (visual) {
      case FoundationMapNodeVisual.completed:
      case FoundationMapNodeVisual.current:
        return palette.face;
      case FoundationMapNodeVisual.available:
        return FoundationPathLayout.availableFace;
      case FoundationMapNodeVisual.locked:
      case FoundationMapNodeVisual.coming:
        return FoundationPathLayout.lockedFace;
    }
  }

  Color get _edge {
    if (isChapterEntry) return palette.edge;
    switch (visual) {
      case FoundationMapNodeVisual.completed:
      case FoundationMapNodeVisual.current:
        return palette.edge;
      case FoundationMapNodeVisual.available:
        return FoundationPathLayout.availableEdge;
      case FoundationMapNodeVisual.locked:
      case FoundationMapNodeVisual.coming:
        return FoundationPathLayout.lockedEdge;
    }
  }

  Color get _iconColor {
    if (isChapterEntry) return Colors.white;
    switch (visual) {
      case FoundationMapNodeVisual.completed:
      case FoundationMapNodeVisual.current:
        return Colors.white;
      case FoundationMapNodeVisual.available:
        return FoundationPathLayout.availableIcon;
      case FoundationMapNodeVisual.locked:
      case FoundationMapNodeVisual.coming:
        return FoundationPathLayout.lockedIcon;
    }
  }

  static const _pinAvatar = 44.0 *
      FoundationPathLayout.mapScale *
      FoundationPathLayout.nodeScale *
      1.2;
  static const _pinBorder = 3.0 *
      FoundationPathLayout.mapScale *
      FoundationPathLayout.nodeScale *
      1.2;
  static const _pinTip = 8.0 *
      FoundationPathLayout.mapScale *
      FoundationPathLayout.nodeScale *
      1.2;
  static const _pinOverlap = 5.0 *
      FoundationPathLayout.mapScale *
      FoundationPathLayout.nodeScale *
      1.2;

  @override
  void initState() {
    super.initState();
    _press = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
      reverseDuration: const Duration(milliseconds: 150),
    );
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCurrent = visual == FoundationMapNodeVisual.current;
    final size = _size;
    const pinRing = _pinAvatar + _pinBorder * 2;
    const pinHeight = _pinAvatar + _pinBorder * 2 + _pinTip - 2;
    const pinAbove = pinHeight - _pinOverlap;
    final icon = FoundationMapTypeIcon(
      node: node,
      visual: visual,
      color: _iconColor,
      nodeSize: size,
      isChapterEntry: isChapterEntry,
    );

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => _press.forward(),
      onPointerUp: (_) => _press.reverse(),
      onPointerCancel: (_) => _press.reverse(),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: _press,
          builder: (context, child) {
            final t = Curves.easeOut.transform(_press.value);
            final sink = FoundationPathLayout.depth * 0.85 * t;
            final pressScale = 1.0 - 0.04 * t;
            return SizedBox(
              width: size,
              height: size + FoundationPathLayout.depth,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Transform.scale(
                    scale: pressScale,
                    alignment: Alignment.bottomCenter,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _VectorNode(
                          size: size,
                          face: _face,
                          edge: _edge,
                          press: t,
                          child: child!,
                        ),
                        if (isCurrent)
                          Positioned(
                            left: (size - pinRing) / 2,
                            top: -pinAbove + sink + 10,
                            child: RepaintBoundary(
                              child: MapProfilePin(
                                avatarSize: _pinAvatar,
                                borderWidth: _pinBorder,
                                tipHeight: _pinTip,
                                borderColor: Colors.white,
                                outlineColor: const Color(0xFFE8E5E1),
                                shadowColor:
                                    const Color.fromRGBO(0, 0, 0, 0.12),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (widget.showStartLabel)
                    Positioned(
                      top: size + FoundationPathLayout.depth + 6,
                      left: -((220 - size) / 2),
                      width: 220,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFD93D),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'เริ่ม',
                            style: AppTheme.thai(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF1A1A1A),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
          child: icon,
        ),
      ),
    );
  }
}

class FoundationCurrentNodeHalo extends StatefulWidget {
  const FoundationCurrentNodeHalo({
    super.key,
    required this.size,
    required this.color,
  });

  final double size;
  final Color color;

  @override
  State<FoundationCurrentNodeHalo> createState() =>
      _FoundationCurrentNodeHaloState();
}

class _FoundationCurrentNodeHaloState extends State<FoundationCurrentNodeHalo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_pulse.value);
        final alpha = 0.16 + 0.04 * t;
        return Transform.scale(
          scale: 1.0 + 0.025 * t,
          alignment: Alignment.bottomCenter,
          child: _CurrentNodeHalo(
            size: widget.size,
            color: widget.color.withValues(alpha: alpha),
          ),
        );
      },
    );
  }
}

class _CurrentNodeHalo extends StatelessWidget {
  const _CurrentNodeHalo({
    required this.size,
    required this.color,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pad = FoundationPathLayout.currentHaloPad;
    final haloSize = size + pad * 2;
    return SizedBox(
      width: haloSize,
      height: haloSize,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          boxShadow: [
            BoxShadow(
              color: color,
              blurRadius: 12,
              spreadRadius: 0,
            ),
          ],
        ),
      ),
    );
  }
}

class _VectorNode extends StatelessWidget {
  const _VectorNode({
    required this.size,
    required this.face,
    required this.edge,
    required this.child,
    required this.press,
  });

  final double size;
  final Color face;
  final Color edge;
  final Widget child;
  final double press;

  @override
  Widget build(BuildContext context) {
    final depth = FoundationPathLayout.depth;
    final faceTop = depth * 0.85 * press;
    return SizedBox(
      width: size,
      height: size + depth,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: depth,
            left: 0,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: edge,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF46310A).withValues(alpha: 0.16),
                    blurRadius: 18,
                    offset: const Offset(0, 11),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: faceTop,
            left: 0,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: face,
              ),
              alignment: Alignment.center,
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}
