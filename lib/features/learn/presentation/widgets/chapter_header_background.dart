import 'package:flutter/material.dart';

/// Chapter accordion header art: slightly translucent, faded at the top edge.
class ChapterHeaderBackground extends StatelessWidget {
  const ChapterHeaderBackground({
    super.key,
    required this.asset,
    this.alignment = Alignment.center,
  });

  final String asset;
  final Alignment alignment;

  static const imageOpacity = 0.8;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) {
          return const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00FFFFFF), Color(0xFFFFFFFF)],
            stops: [0.0, 0.28],
          ).createShader(bounds);
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: imageOpacity,
              child: Image.asset(
                asset,
                fit: BoxFit.cover,
                alignment: alignment,
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.black.withValues(alpha: 0.18),
                    Colors.black.withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 0.55],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
