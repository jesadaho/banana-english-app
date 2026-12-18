import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/entities/entities.dart' show SubscriptionTier;
import '../../../core/config/content_locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/catalog_avatar.dart';
import '../domain/live_talk_room.dart';
import 'live_talk_host_badge.dart';

abstract final class LiveTalkColors {
  /// "On air" sound-wave colour on light pages — Live Talk purple, so it
  /// matches the section title and room cards. (Green stays for "speaking"
  /// inside the room.)
  static const live = purple;

  /// Text / link / accent purple on light pages.
  static const purple = Color(0xFF6A52BF);

  /// Room card gradient (top-left → bottom-right). Softer than the old
  /// electric violet so it sits with the app's cream / yellow palette.
  static const cardStart = Color(0xFF7660C9);
  static const cardEnd = Color(0xFF5E48B3);
  static const purpleDeep = cardEnd;

  /// Deeper top-left → lighter lavender bottom-right, like the reference.
  static const cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [cardEnd, cardStart, Color(0xFF9479DA)],
    stops: [0, 0.55, 1],
  );
  static const ink = Color(0xFF17385E);
}

class LiveTalkMiniCard extends StatelessWidget {
  const LiveTalkMiniCard({
    super.key,
    required this.room,
    required this.locale,
    required this.onTap,
  });

  final LiveTalkRoom room;
  final ContentLocale locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(18));
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          decoration: const BoxDecoration(
            borderRadius: radius,
            gradient: LiveTalkColors.cardGradient,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              children: [
                const Positioned.fill(child: _LiveCardSheen()),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (room.isWaiting)
                            const Icon(Icons.schedule, color: Colors.white, size: 15)
                          else
                            const LiveSoundWave(color: Colors.white, height: 12),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              room.title,
                              style: AppTheme.latin(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xFFE9E1FF),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              room.host.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.latin(
                                fontSize: 13,
                                color: const Color(0xFFE8E0FF),
                              ),
                            ),
                          ),
                          if (room.host.hostLevel !=
                              LiveTalkHostLevel.none) ...[
                            const SizedBox(width: 4),
                            HostLevelDot(level: room.host.hostLevel),
                          ],
                          const SizedBox(width: 7),
                          _HostLabel(
                            text: ContentLocaleResolver.liveTalkHost(locale),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _MiniRoomStats(room: room, locale: locale),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft light ribbons sweeping up to the bottom-right (no circles).
class _LiveCardSheen extends StatelessWidget {
  const _LiveCardSheen();

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(child: CustomPaint(painter: _SheenPainter()));
  }
}

class _SheenPainter extends CustomPainter {
  const _SheenPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;

    // Wide soft ribbon.
    final ribbon = Path()
      ..moveTo(w * 0.30, h)
      ..cubicTo(w * 0.55, h * 0.92, w * 0.78, h * 0.72, w, h * 0.38)
      ..lineTo(w, h * 0.62)
      ..cubicTo(w * 0.84, h * 0.86, w * 0.66, h * 0.98, w * 0.52, h)
      ..close();
    canvas.drawPath(
      ribbon,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x00FFFFFF), Color(0x24FFFFFF)],
        ).createShader(Rect.fromLTWH(w * 0.3, 0, w * 0.7, h)),
    );

    // Two thin light streaks.
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final p1 = Path()
      ..moveTo(w * 0.42, h * 1.02)
      ..cubicTo(w * 0.62, h * 0.9, w * 0.82, h * 0.7, w * 1.02, h * 0.46);
    canvas.drawPath(
      p1,
      line
        ..strokeWidth = 1.4
        ..shader = const LinearGradient(
          colors: [Color(0x00FFFFFF), Color(0x55FFFFFF)],
        ).createShader(Rect.fromLTWH(w * 0.42, 0, w * 0.6, h)),
    );
    final p2 = Path()
      ..moveTo(w * 0.58, h * 1.04)
      ..cubicTo(w * 0.74, h * 0.94, w * 0.88, h * 0.82, w * 1.02, h * 0.66);
    canvas.drawPath(
      p2,
      line
        ..strokeWidth = 1
        ..shader = const LinearGradient(
          colors: [Color(0x00FFFFFF), Color(0x3DFFFFFF)],
        ).createShader(Rect.fromLTWH(w * 0.58, 0, w * 0.44, h)),
    );
  }

  @override
  bool shouldRepaint(covariant _SheenPainter oldDelegate) => false;
}

class LiveTalkLargeCard extends StatelessWidget {
  const LiveTalkLargeCard({
    super.key,
    required this.room,
    required this.locale,
    required this.onTap,
  });

  final LiveTalkRoom room;
  final ContentLocale locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            gradient: LiveTalkColors.cardGradient,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Stack(
              children: [
                const Positioned.fill(child: _LiveCardSheen()),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(17, 15, 17, 13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const LiveSoundWave(
                                  color: Colors.white, height: 10),
                              const SizedBox(width: 5),
                              Text(
                                room.isWaiting
                                    ? (ContentLocaleResolver.isEnglish(locale) ? 'WAITING' : 'เปิดให้เข้ารอ')
                                    : 'LIVE',
                                style: AppTheme.latin(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const Spacer(),
                              const Icon(Icons.chevron_right_rounded,
                                  color: Color(0xFFE9E1FF)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            room.title,
                            style: AppTheme.latin(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          if (room.description.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              room.description,
                              style: AppTheme.thai(
                                fontSize: 12,
                                color: const Color(0xFFEEE8FF),
                              ),
                            ),
                          ],
                          const SizedBox(height: 11),
                          _RoomStats(room: room, locale: locale),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 17, vertical: 9),
                      color: const Color(0x24241150),
                      child: Row(
                        children: [
                          _MiniAvatar(
                              person: room.host, size: 21, border: false),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              room.host.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.latin(
                                  fontSize: 12, color: Colors.white),
                            ),
                          ),
                          if (room.host.hostLevel !=
                              LiveTalkHostLevel.none) ...[
                            const SizedBox(width: 4),
                            HostLevelDot(level: room.host.hostLevel),
                          ],
                          const SizedBox(width: 8),
                          _HostLabel(
                              text: ContentLocaleResolver.liveTalkHost(locale)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniRoomStats extends StatelessWidget {
  const _MiniRoomStats({required this.room, required this.locale});

  final LiveTalkRoom room;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final speakers = ContentLocaleResolver.liveTalkSpeakers(locale);
    final listeners = ContentLocaleResolver.liveTalkListeners(locale);
    const muted = Color(0xFFE8E0FF);
    return Row(
      children: [
        const Icon(Icons.person_rounded, size: 16, color: muted),
        const SizedBox(width: 6),
        Text(
          '${room.speakerCount}/${room.speakerCap} $speakers',
          style: AppTheme.latin(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 1,
          height: 14,
          color: const Color(0x55FFFFFF),
        ),
        const SizedBox(width: 12),
        const Icon(Icons.headphones_rounded, size: 16, color: muted),
        const SizedBox(width: 6),
        Text(
          '${room.listenerCount}/${room.listenerCap} $listeners',
          style: AppTheme.latin(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _RoomStats extends StatelessWidget {
  const _RoomStats({required this.room, required this.locale});

  final LiveTalkRoom room;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _AvatarStack(people: room.speakers),
        const SizedBox(width: 8),
        Text(
          '${room.speakerCount}/${room.speakerCap}',
          style: AppTheme.latin(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        if (room.isFull) ...[
          const SizedBox(width: 6),
          Text(
            ContentLocaleResolver.liveTalkFull(locale),
            style: AppTheme.thai(fontSize: 10, color: const Color(0xFFFFF0C7)),
          ),
        ],
        const Spacer(),
        const Icon(Icons.headphones_outlined, size: 15, color: Colors.white),
        const SizedBox(width: 7),
        Text(
          '${room.listenerCount}/${room.listenerCap}',
          style: AppTheme.latin(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack({required this.people});

  final List<LiveTalkPerson> people;

  @override
  Widget build(BuildContext context) {
    final shown = people.take(3).toList();
    if (shown.isEmpty) return const SizedBox(width: 0, height: 24);
    return SizedBox(
      width: 24.0 + (shown.length - 1) * 16,
      height: 24,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: i * 16.0,
              child: _MiniAvatar(person: shown[i], size: 24),
            ),
        ],
      ),
    );
  }
}

/// Real user avatar in a soft circle; initials only if the image fails.
/// [border] = ring in the card purple so stacked avatars separate cleanly.
class _MiniAvatar extends StatelessWidget {
  const _MiniAvatar({
    required this.person,
    required this.size,
    this.border = true,
  });

  final LiveTalkPerson person;
  final double size;
  final bool border;

  static const _bg = Color(0xFFF1EDFB);
  static const _ring = LiveTalkColors.cardEnd;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _bg,
        // Paid avatars bring their own silver/gold ring. Keep the card ring
        // only for free avatars, so the two outlines do not compete.
        border: person.subscriptionTier == SubscriptionTier.free
            ? Border.all(
                color: border ? _ring : Colors.white.withValues(alpha: 0.35),
                width: border ? 2 : 1,
              )
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: CatalogAvatar(
          avatarId: person.avatarId,
          size: size,
          membership: person.subscriptionTier),
    );
  }
}

class _HostLabel extends StatelessWidget {
  const _HostLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: AppTheme.latin(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: const Color(0xFFF1EAFF),
        ),
      ),
    );
  }
}

/// Small "on air" sound wave: four bars that bounce out of phase.
/// Static bars when the OS asks for reduced motion.
class LiveSoundWave extends StatefulWidget {
  const LiveSoundWave({
    super.key,
    this.color = LiveTalkColors.live,
    this.height = 12,
  });

  final Color color;
  final double height;

  @override
  State<LiveSoundWave> createState() => _LiveSoundWaveState();
}

class _LiveSoundWaveState extends State<LiveSoundWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  static const _phase = [0.0, 0.55, 0.2, 0.75];
  static const _rest = [0.45, 0.8, 0.6, 0.4];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final h = widget.height;
    final barWidth = (h / 5).clamp(2.0, 3.0);
    final gap = barWidth * 0.75;

    double level(int i, double t) =>
        0.3 + 0.7 * (0.5 + 0.5 * math.sin(2 * math.pi * (t + _phase[i])));

    Widget bars(double t) => Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) SizedBox(width: gap),
              Container(
                width: barWidth,
                height: h * (reduce ? _rest[i] : level(i, t)),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(barWidth),
                ),
              ),
            ],
          ],
        );

    return ExcludeSemantics(
      child: SizedBox(
        height: h,
        child: reduce
            ? bars(0)
            : AnimatedBuilder(
                animation: _c,
                builder: (_, __) => bars(_c.value),
              ),
      ),
    );
  }
}
