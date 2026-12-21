import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/ui_v2_game_result_copy.dart';
import '../domain/ui_v2_lesson_stats.dart';
import 'ui_v2_chrome.dart';
import 'ui_v2_transitions.dart';

/// One item the learner missed, for the "practise a bit more" sheet.
class UiV2GameMiss {
  const UiV2GameMiss({
    required this.text,
    required this.translation,
    this.emoji,
  });

  final String text;
  final String translation;
  final String? emoji;
}

/// v2 result for path games (Say It, New Words): Capy holds a sign, one
/// headline, the score, then Next. Misses wait behind a pill; a top result
/// lights up gold and the share button.
class UiV2GameResultBody extends StatefulWidget {
  const UiV2GameResultBody({
    super.key,
    required this.locale,
    required this.gameName,
    required this.unit,
    required this.correct,
    required this.total,
    required this.copy,
    required this.misses,
    required this.leaving,
    required this.onContinue,
    required this.onReplay,
    required this.onSpeak,
    required this.onShare,
    this.elapsedSec,
  });

  final ContentLocale locale;

  /// English game name, shown in capitals above the headline.
  final String gameName;

  /// ประโยค / คำ (or sentences / words).
  final String unit;
  final int correct;
  final int total;
  final int? elapsedSec;
  final UiV2GameResultCopy copy;
  final List<UiV2GameMiss> misses;
  final bool leaving;
  final VoidCallback onContinue;
  final VoidCallback onReplay;
  final ValueChanged<String> onSpeak;
  final ValueChanged<Rect?> onShare;

  static const shareKey = ValueKey('ui_v2_game_share');
  static const practiceKey = ValueKey('ui_v2_game_practice');
  static const continueKey = ValueKey('ui_v2_game_continue');

  @override
  State<UiV2GameResultBody> createState() => _UiV2GameResultBodyState();
}

class _UiV2GameResultBodyState extends State<UiV2GameResultBody>
    with TickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: Duration(seconds: widget.copy.rare ? 18 : 30),
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  final _shareButtonKey = GlobalKey();

  bool get _perfect => widget.total > 0 && widget.correct >= widget.total;
  bool get _hot => _perfect || widget.copy.rare;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _spin.stop();
      _pulse.stop();
    } else if (_hot) {
      if (!_spin.isAnimating) _spin.repeat();
      if (!_pulse.isAnimating) {
        Future<void>.delayed(const Duration(milliseconds: 1600), () {
          if (mounted && !_pulse.isAnimating) _pulse.repeat();
        });
      }
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    _pulse.dispose();
    super.dispose();
  }

  Rect? _shareOrigin() {
    final box =
        _shareButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  void _openPractice() {
    HapticFeedback.selectionClick();
    showUiV2GamePracticeSheet(
      context: context,
      locale: widget.locale,
      misses: widget.misses,
      onSpeak: widget.onSpeak,
    );
  }

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(widget.locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final total = widget.total;
    final pct = total == 0 ? 0 : (widget.correct * 100 / total).round();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final media = MediaQuery.of(context);

    return ColoredBox(
      color: UiV2Colors.page,
      child: Stack(
        children: [
          if (_hot)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: media.size.height * 0.62,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.1),
                      radius: 0.9,
                      colors: widget.copy.rare
                          ? const [
                              Color(0xFFFFD653),
                              Color(0xFFFFE9A6),
                              Color(0xFFFFF7DD),
                              Color(0x00FFFCF8),
                            ]
                          : const [
                              Color(0xFFFFE7A1),
                              Color(0xFFFFF3CF),
                              Color(0x00FFFCF8),
                            ],
                      stops: widget.copy.rare
                          ? const [0, 0.38, 0.62, 0.95]
                          : const [0, 0.45, 0.92],
                    ),
                  ),
                ),
              ),
            ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  // Centred in the space above the button on tall phones;
                  // scrolls when the screen is too short.
                  child: LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      padding: const EdgeInsets.only(top: 20, bottom: 8),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                            minHeight: math.max(0, box.maxHeight - 28)),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.copy.rare)
                              UiV2Enter(
                                delay: const Duration(milliseconds: 60),
                                fromScale: 0.7,
                                child: _RareChip(
                                  label: en
                                      ? '✦ GOLD SIGN · RARE'
                                      : '✦ ป้ายทอง · RARE',
                                  textStyle: textStyle,
                                ),
                              ),
                            if (widget.copy.rare) const SizedBox(height: 8),
                            UiV2Enter(
                              delay: Duration.zero,
                              dy: 10,
                              fromScale: 0.85,
                              child: _ArtWithRays(
                                sign: widget.copy.sign,
                                gold: widget.copy.rare,
                                rays: _hot,
                                rare: widget.copy.rare,
                                spin: _spin,
                                animate: !still,
                              ),
                            ),
                            UiV2Enter(
                              delay: const Duration(milliseconds: 120),
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                        text: widget.gameName.toUpperCase()),
                                    if (_perfect)
                                      const TextSpan(
                                        text: ' · PERFECT',
                                        style:
                                            TextStyle(color: Color(0xFFD48A00)),
                                      ),
                                  ],
                                ),
                                style: AppTheme.latin(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _hot
                                      ? const Color(0xFFB07A12)
                                      : const Color(0xFF3E86B5),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            UiV2Enter(
                              delay: const Duration(milliseconds: 170),
                              fromScale: 0.9,
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 24),
                                child: Text(
                                  widget.copy.headline,
                                  key: const ValueKey('ui_v2_game_headline'),
                                  textAlign: TextAlign.center,
                                  style: textStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.w700,
                                    color: UiV2Colors.ink,
                                    height: 1.25,
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
                              child: Column(
                                children: [
                                  UiV2Enter(
                                    delay: const Duration(milliseconds: 250),
                                    child: _ScoreCard(
                                      label: en ? 'Correct' : 'ตอบถูก',
                                      correct: widget.correct,
                                      total: total,
                                      instant: still,
                                      textStyle: textStyle,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  UiV2Enter(
                                    delay: const Duration(milliseconds: 330),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: _StatTile(
                                            value: '$pct%',
                                            label: ContentLocaleResolver
                                                .uiV2Accuracy(widget.locale),
                                            textStyle: textStyle,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: _StatTile(
                                            value: widget.elapsedSec == null
                                                ? '—'
                                                : formatUiV2Elapsed(
                                                    widget.elapsedSec!),
                                            label:
                                                en ? 'Time used' : 'เวลาที่ใช้',
                                            textStyle: textStyle,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (widget.misses.isNotEmpty) ...[
                                    const SizedBox(height: 16),
                                    UiV2Enter(
                                      delay: const Duration(milliseconds: 400),
                                      child: _PracticePill(
                                        key: UiV2GameResultBody.practiceKey,
                                        label: en
                                            ? 'Practise ${widget.misses.length} more ${widget.unit}'
                                            : 'ฝึกอีก ${widget.misses.length} ${widget.unit}',
                                        more: en ? 'See' : 'ดู',
                                        textStyle: textStyle,
                                        onTap: _openPractice,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                UiV2Enter(
                  delay: const Duration(milliseconds: 460),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                    child: UiV2PrimaryButton(
                      key: UiV2GameResultBody.continueKey,
                      label: ContentLocaleResolver.uiV2Continue(widget.locale),
                      enabled: !widget.leaving,
                      textStyle: textStyle,
                      onPressed: widget.leaving ? null : widget.onContinue,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: widget.leaving ? null : widget.onReplay,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(
                    en ? 'Play again' : 'เล่นอีกครั้ง',
                    style: textStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: UiV2Colors.muted,
                  ),
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
          Positioned(
            top: media.padding.top + 10,
            right: 16,
            child: _ShareButton(
              key: UiV2GameResultBody.shareKey,
              anchorKey: _shareButtonKey,
              hot: _hot,
              pulse: _pulse,
              tooltip: en ? 'Share' : 'แชร์',
              onTap: () => widget.onShare(_shareOrigin()),
            ),
          ),
        ],
      ),
    );
  }
}

/// Capy holding a sign; the sign text is drawn over a blank board.
class UiV2CapySign extends StatelessWidget {
  const UiV2CapySign({
    super.key,
    required this.sign,
    required this.gold,
    required this.height,
  });

  final String sign;
  final bool gold;
  final double height;

  static const blankAsset = 'assets/images/ui_v2/capy-sign-blank.webp';
  static const goldAsset = 'assets/images/ui_v2/capy-sign-gold.webp';

  // Where the plaque sits in the 872x1180 art (measured from the render).
  static const _aspect = 872 / 1180;
  static const _signX = 440 / 872;
  static const _signY = 762 / 1180;
  static const _signWidth = 0.52;
  static const _signHeight = 0.19;
  static const _fontScale = 0.25;
  static const _tilt = 0.0;

  @override
  Widget build(BuildContext context) {
    final width = height * _aspect;
    final boxW = width * _signWidth;
    final boxH = height * _signHeight;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Image.asset(
              gold ? goldAsset : blankAsset,
              fit: BoxFit.contain,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
            ),
          ),
          Positioned(
            left: width * _signX - boxW / 2,
            top: height * _signY - boxH / 2,
            width: boxW,
            height: boxH,
            child: Transform.rotate(
              angle: _tilt,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  sign,
                  key: const ValueKey('ui_v2_copy_sign_text'),
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: 'Mitr',
                    fontWeight: FontWeight.w600,
                    fontSize: width * _fontScale,
                    height: 1.1,
                    color: gold
                        ? const Color(0xFF492000)
                        : const Color(0xFF401D0C),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens the list of missed items with a speaker on each.
Future<void> showUiV2GamePracticeSheet({
  required BuildContext context,
  required ContentLocale locale,
  required List<UiV2GameMiss> misses,
  required ValueChanged<String> onSpeak,
}) {
  final en = ContentLocaleResolver.isEnglish(locale);
  final textStyle = en ? AppTheme.latin : AppTheme.thai;
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: UiV2Colors.page,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (sheetContext) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(sheetContext).size.height * 0.8,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2D7CB),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                en ? 'Practise a bit more' : 'ฝึกอีกนิด',
                style: textStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: UiV2Colors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                en
                    ? 'Tap 🔊 to listen, then say it'
                    : 'แตะ 🔊 ฟังแล้วลองพูดตาม',
                style: textStyle(fontSize: 14, color: UiV2Colors.muted),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: misses.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _MissCard(
                    miss: misses[i],
                    textStyle: textStyle,
                    onSpeak: onSpeak,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              UiV2PrimaryButton(
                label: en ? 'Got it' : 'เข้าใจแล้ว',
                textStyle: textStyle,
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

typedef _TextStyleFn = TextStyle Function({
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
  double? height,
});

class _MissCard extends StatelessWidget {
  const _MissCard({
    required this.miss,
    required this.textStyle,
    required this.onSpeak,
  });

  final UiV2GameMiss miss;
  final _TextStyleFn textStyle;
  final ValueChanged<String> onSpeak;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: UiV2Colors.cardLine),
      ),
      child: Row(
        children: [
          if (miss.emoji != null && miss.emoji!.isNotEmpty) ...[
            Text(miss.emoji!, style: AppTheme.emoji(26)),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  miss.text,
                  style: AppTheme.latin(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: UiV2Colors.ink,
                  ),
                ),
                if (miss.translation.isNotEmpty)
                  Text(
                    miss.translation,
                    style: AppTheme.thai(fontSize: 13, color: UiV2Colors.muted),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => onSpeak(miss.text),
            tooltip: 'Listen',
            icon: const Icon(Icons.volume_up_rounded),
            color: UiV2Colors.speakInk,
            style: IconButton.styleFrom(
              backgroundColor: UiV2Colors.speakBg,
            ),
          ),
        ],
      ),
    );
  }
}

class _ArtWithRays extends StatelessWidget {
  const _ArtWithRays({
    required this.sign,
    required this.gold,
    required this.rays,
    required this.rare,
    required this.spin,
    required this.animate,
  });

  final String sign;
  final bool gold;
  final bool rays;
  final bool rare;
  final Animation<double> spin;
  final bool animate;

  static const _artHeight = 180.0;

  @override
  Widget build(BuildContext context) {
    final art = _Bob(
      animate: animate,
      child: UiV2CapySign(sign: sign, gold: gold, height: _artHeight),
    );
    if (!rays) return art;
    return SizedBox(
      height: _artHeight,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned(
            top: _artHeight * 0.58 - 170,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: spin,
                builder: (_, __) => Transform.rotate(
                  angle: spin.value * 2 * math.pi,
                  child: CustomPaint(
                    size: const Size(340, 340),
                    painter: UiV2RaysPainter(strength: rare ? 1 : 0.55),
                  ),
                ),
              ),
            ),
          ),
          art,
        ],
      ),
    );
  }
}

/// Soft white sun rays that fade out from the centre.
class UiV2RaysPainter extends CustomPainter {
  const UiV2RaysPainter({this.strength = 1});

  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.75 * strength),
          Colors.white.withValues(alpha: 0.45 * strength),
          Colors.white.withValues(alpha: 0),
        ],
        stops: const [0, 0.4, 1],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    const count = 15;
    const wedge = 9 * math.pi / 180;
    for (var i = 0; i < count; i++) {
      final a = i * 2 * math.pi / count;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..arcTo(Rect.fromCircle(center: c, radius: r), a, wedge, false)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(UiV2RaysPainter old) => old.strength != strength;
}

class _Bob extends StatefulWidget {
  const _Bob({required this.child, required this.animate});

  final Widget child;
  final bool animate;

  @override
  State<_Bob> createState() => _BobState();
}

class _BobState extends State<_Bob> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, -5 * _c.value),
          child: child,
        ),
        child: widget.child,
      );
}

class _RareChip extends StatefulWidget {
  const _RareChip({required this.label, required this.textStyle});

  final String label;
  final _TextStyleFn textStyle;

  @override
  State<_RareChip> createState() => _RareChipState();
}

class _RareChipState extends State<_RareChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!still && !_c.isAnimating) _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween(begin: 1.0, end: 1.06)
          .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          gradient: const LinearGradient(
            colors: [Color(0xFFF2A91A), Color(0xFFFFD23F), Color(0xFFF2A91A)],
          ),
          boxShadow: const [
            BoxShadow(color: Color(0xFFC98A0F), offset: Offset(0, 3)),
          ],
        ),
        child: Text(
          widget.label,
          key: const ValueKey('ui_v2_game_rare_chip'),
          style: AppTheme.latin(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF5A3600),
          ),
        ),
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({
    required this.label,
    required this.correct,
    required this.total,
    required this.instant,
    required this.textStyle,
  });

  final String label;
  final int correct;
  final int total;
  final bool instant;
  final _TextStyleFn textStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 118),
      decoration: BoxDecoration(
        color: UiV2Colors.speakBg,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: UiV2Colors.speakLine, width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0xFFC5E7F7), offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: textStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: UiV2Colors.speakInk,
            ),
          ),
          TweenAnimationBuilder<double>(
            key: const ValueKey('ui_v2_game_score'),
            tween: Tween(begin: 0, end: correct.toDouble()),
            duration: Duration(milliseconds: instant ? 0 : 1050),
            curve: const Interval(0.33, 1, curve: Curves.easeOutCubic),
            builder: (context, value, _) => Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${value.round()}',
                    style: const TextStyle(
                      fontFamily: 'LilitaOne',
                      fontSize: 54,
                      height: 1.1,
                      color: UiV2Colors.speakInk,
                    ),
                  ),
                  TextSpan(
                    text: ' / $total',
                    style: textStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: UiV2Colors.speakInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    required this.textStyle,
  });

  final String value;
  final String label;
  final _TextStyleFn textStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 74,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE9DED0)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'LilitaOne',
              fontSize: 26,
              height: 1,
              color: UiV2Colors.ink,
            ),
          ),
          Text(
            label,
            style: textStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF786A5E),
            ),
          ),
        ],
      ),
    );
  }
}

class _PracticePill extends StatelessWidget {
  const _PracticePill({
    super.key,
    required this.label,
    required this.more,
    required this.textStyle,
    required this.onTap,
  });

  final String label;
  final String more;
  final _TextStyleFn textStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFF6F0),
      shape: const StadiumBorder(side: BorderSide(color: Color(0xFFF0D9CB))),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 9, 12, 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: textStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFB5643F),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                more,
                style: textStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFC98468),
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: Color(0xFFC98468),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShareButton extends StatelessWidget {
  const _ShareButton({
    super.key,
    required this.anchorKey,
    required this.hot,
    required this.pulse,
    required this.tooltip,
    required this.onTap,
  });

  final GlobalKey anchorKey;
  final bool hot;
  final Animation<double> pulse;
  final String tooltip;
  final VoidCallback onTap;

  /// A quick wiggle near the end of each 2.4 s loop, then rest.
  static double _scale(double t) {
    if (t < 0.7) return 1;
    if (t < 0.8) return 1 + 0.14 * ((t - 0.7) / 0.1);
    if (t < 0.9) return 1.14 - 0.08 * ((t - 0.8) / 0.1);
    return 1.06 - 0.06 * ((t - 0.9) / 0.1);
  }

  static double _turn(double t) {
    if (t < 0.7) return 0;
    if (t < 0.8) return -0.1 * ((t - 0.7) / 0.1);
    if (t < 0.9) return -0.1 + 0.17 * ((t - 0.8) / 0.1);
    return 0.07 * (1 - (t - 0.9) / 0.1);
  }

  @override
  Widget build(BuildContext context) {
    final button = Material(
      key: anchorKey,
      // Always white; a perfect run still draws the eye with the wiggle.
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE9DED0)),
      ),
      shadowColor: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(
            Theme.of(context).platform == TargetPlatform.iOS
                ? Icons.ios_share_rounded
                : Icons.share_rounded,
            size: 20,
            color: const Color(0xFF3B3028),
          ),
        ),
      ),
    );
    final framed = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(color: Color(0xFFE9DED0), offset: Offset(0, 3)),
        ],
      ),
      child: button,
    );
    return Tooltip(
      message: tooltip,
      child: hot
          ? AnimatedBuilder(
              animation: pulse,
              builder: (_, child) => Transform.rotate(
                angle: _turn(pulse.value),
                child: Transform.scale(
                  scale: _scale(pulse.value),
                  child: child,
                ),
              ),
              child: framed,
            )
          : framed,
    );
  }
}
