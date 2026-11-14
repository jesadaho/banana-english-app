import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/in_on_at_content.dart';

/// Tier colors (shared with the result screen chips).
abstract final class InOnAtColors {
  static const inFill = Color(0xFF62BDE9);
  static const onFill = Color(0xFFF58AB4);
  static const atFill = Color(0xFFFFC52F);
  static const navy = Color(0xFF1E3A5F);
  static const correct = Color(0xFF43A047);
  static const wrong = Color(0xFFE53935);

  static Color fill(String answer) => switch (answer) {
    'in' => inFill,
    'on' => onFill,
    _ => atFill,
  };
}

/// Upside-down triangle: in (widest) → on → at (tip).
///
/// [highlight] lights one tier and fades the others; [chipWord] drops a word
/// into the lit tier (with a check when [chipCorrect]).
class InOnAtTriangle extends StatelessWidget {
  const InOnAtTriangle({
    super.key,
    required this.copy,
    this.tierHeight = 54,
    this.gap = 4,
    this.highlight,
    this.chipWord,
    this.chipCorrect = false,
    this.showCategories = true,
    this.atCategoryBelow = true,
  });

  final InOnAtTierCopy copy;
  final double tierHeight;
  final double gap;
  final String? highlight;
  final String? chipWord;
  final bool chipCorrect;
  final bool showCategories;

  /// Learn screen: "เวลาเป๊ะ ๆ" under the tip so it isn't clipped.
  final bool atCategoryBelow;

  @override
  Widget build(BuildContext context) {
    final big = tierHeight >= 90;
    final labelSize = big ? 34.0 : 20.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _tier('in', 0, copy.inTh, labelSize, big),
        SizedBox(height: gap),
        _tier('on', 1, copy.onTh, labelSize, big),
        SizedBox(height: gap),
        _tier('at', 2, copy.atTh, big ? 28.0 : 18.0, big),
        if (atCategoryBelow && showCategories && highlight == null) ...[
          const SizedBox(height: 4),
          Text(
            copy.atTh,
            textAlign: TextAlign.center,
            style: AppTheme.thai(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.charcoal,
            ),
          ),
        ],
      ],
    );
  }

  double _opacity(String answer) =>
      highlight == null || highlight == answer ? 1 : 0.25;

  Widget _label(String text, double size) => Text(
    text,
    style: AppTheme.latin(
      fontSize: size,
      fontWeight: FontWeight.w800,
      color: AppColors.charcoal,
      height: 1,
    ),
  );

  Widget _chip() => Container(
    height: 28,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      border: chipCorrect
          ? null
          : Border.all(color: InOnAtColors.atFill, width: 2),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.12),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (chipCorrect) ...[
          const Icon(
            Icons.check_rounded,
            size: 14,
            color: InOnAtColors.correct,
          ),
          const SizedBox(width: 4),
        ],
        Text(
          chipWord!,
          style: AppTheme.latin(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.charcoal,
          ),
        ),
      ],
    ),
  );

  Widget _tier(
    String answer,
    int index,
    String category,
    double size,
    bool big,
  ) {
    final showChip = chipWord != null && highlight == answer;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      opacity: _opacity(answer),
      child: ClipPath(
        clipper: _TierClipper(index),
        child: Container(
          height: tierHeight,
          color: InOnAtColors.fill(answer),
          alignment: answer == 'at' ? Alignment.topCenter : Alignment.center,
          padding: answer == 'at'
              ? EdgeInsets.only(top: big ? 10 : 4)
              : EdgeInsets.zero,
          child: showChip
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _label(answer, size),
                    const SizedBox(width: 10),
                    Flexible(child: _chip()),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: answer == 'at'
                      ? MainAxisAlignment.start
                      : MainAxisAlignment.center,
                  children: [
                    _label(answer, size),
                    if (showCategories &&
                        highlight == null &&
                        !(answer == 'at' && atCategoryBelow)) ...[
                      SizedBox(height: big ? 4 : 2),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: answer == 'at' ? (big ? 28 : 16) : 0,
                        ),
                        child: Text(
                          category,
                          textAlign: TextAlign.center,
                          maxLines: answer == 'in' && big ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.thai(
                            fontSize: big ? 14 : 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.charcoal,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

/// Slices of one inverted triangle split into 3 equal-height bands.
class _TierClipper extends CustomClipper<Path> {
  const _TierClipper(this.index);

  final int index;

  @override
  Path getClip(Size size) {
    if (size.isEmpty) return Path();
    final w = size.width;
    final h = size.height;
    final topInset = w * index / 6;
    final bottomInset = w * (index + 1) / 6;
    final vertices = <Offset>[
      Offset(topInset, 0),
      Offset(w - topInset, 0),
      if (index == 2)
        Offset(w / 2, h)
      else ...[
        Offset(w - bottomInset, h),
        Offset(bottomInset, h),
      ],
    ];
    final path = Path();
    for (var i = 0; i < vertices.length; i++) {
      final vertex = vertices[i];
      final before =
          vertices[(i + vertices.length - 1) % vertices.length] - vertex;
      final after = vertices[(i + 1) % vertices.length] - vertex;
      final radius = (h * 0.17).clamp(0.0, 10.0);
      final beforeDistance = radius.clamp(0.0, before.distance / 2);
      final afterDistance = radius.clamp(0.0, after.distance / 2);
      final entry = vertex + before / before.distance * beforeDistance;
      final exit = vertex + after / after.distance * afterDistance;
      if (i == 0) {
        path.moveTo(entry.dx, entry.dy);
      } else {
        path.lineTo(entry.dx, entry.dy);
      }
      path.quadraticBezierTo(vertex.dx, vertex.dy, exit.dx, exit.dy);
    }
    return path..close();
  }

  @override
  bool shouldReclip(covariant _TierClipper oldClipper) =>
      oldClipper.index != index;
}
