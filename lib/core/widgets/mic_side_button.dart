import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The quiet icon-and-label button beside the mic: hint, subtitles.
class MicSideButton extends StatelessWidget {
  const MicSideButton({
    super.key,
    required this.icon,
    required this.label,
    this.hidden = false,
    required this.onTap,
  });

  static const _color = Color(0xFF6E5645);

  final IconData icon;
  final String label;

  /// Out of the way while the learner speaks.
  final bool hidden;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        ignoring: hidden,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: hidden
              ? 0
              : onTap == null
                  ? .4
                  : 1,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 26, color: _color),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.thai(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: _color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
