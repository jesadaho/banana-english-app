import 'package:flutter/material.dart';

import '../services/tts_text_tokenizer.dart';
import '../theme/app_theme.dart';

/// Renders mixed Thai/English without per-character font fallback gaps.
class MixedLanguageText extends StatelessWidget {
  const MixedLanguageText({
    super.key,
    required this.text,
    this.style,
  });

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final segments = TtsTextTokenizer.tokenize(text);
    final base = style ?? Theme.of(context).textTheme.bodyLarge;

    if (segments.length <= 1) {
      return Text(
        text,
        style: AppTheme.content(
          text: text,
          fontSize: base?.fontSize,
          fontWeight: base?.fontWeight,
          color: base?.color,
          height: base?.height,
          fontStyle: base?.fontStyle,
        ),
      );
    }

    return Text.rich(
      TextSpan(
        children: [
          for (final segment in segments)
            TextSpan(
              text: '${segment.text} ',
              style: segment.languageCode == TtsSegment.thai
                  ? AppTheme.thai(
                      fontSize: base?.fontSize,
                      fontWeight: base?.fontWeight,
                      color: base?.color,
                      height: base?.height,
                      fontStyle: base?.fontStyle,
                    )
                  : AppTheme.latin(
                      fontSize: base?.fontSize,
                      fontWeight: base?.fontWeight,
                      color: base?.color,
                      height: base?.height,
                      fontStyle: base?.fontStyle,
                    ),
            ),
        ],
      ),
    );
  }
}
