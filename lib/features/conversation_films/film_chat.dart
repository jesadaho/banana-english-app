import 'package:flutter/material.dart';

/// The chat under a film's character, as in the demos: the picture stays on
/// the whole screen, and the chat comes up over its lower half.
abstract final class FilmChat {
  static const headerHeight = 60.0;
  static const _rise = Duration(milliseconds: 480);

  /// Where the sheet starts, from the top of the screen. A low screen keeps
  /// room for the words and the microphone.
  static double sheetTop(MediaQueryData media) {
    final low = media.size.height - media.padding.bottom - 134 - 232;
    final top = media.size.height * .526;
    return top < low ? top : low;
  }
}

/// Part of the sheet: comes up from below when the chat opens.
class FilmChatRise extends StatelessWidget {
  const FilmChatRise({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final way = MediaQuery.disableAnimationsOf(context)
        ? 0.0
        : MediaQuery.sizeOf(context).height * .55;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: FilmChat._rise,
      curve: Curves.easeOutCubic,
      builder: (_, v, child) =>
          Transform.translate(offset: Offset(0, v * way), child: child),
      child: child,
    );
  }
}

/// What floats on the picture: fades in with the sheet.
class FilmChatFade extends StatelessWidget {
  const FilmChatFade({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: FilmChat._rise,
        curve: const Interval(.4, 1),
        builder: (_, v, child) => Opacity(opacity: v, child: child),
        child: child,
      );
}

/// The picture behind the chat. Once the sheet is up, only the part above it
/// is drawn. Goes in a [Stack].
class FilmChatPicture extends StatefulWidget {
  const FilmChatPicture({super.key, required this.child});

  final Widget child;

  @override
  State<FilmChatPicture> createState() => _FilmChatPictureState();
}

class _FilmChatPictureState extends State<FilmChatPicture>
    with SingleTickerProviderStateMixin {
  late final _rising =
      AnimationController(vsync: this, duration: FilmChat._rise)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) setState(() {});
        })
        ..forward();

  @override
  void dispose() {
    _rising.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      // The sheet's round corners show a little of the picture.
      height: _rising.isCompleted
          ? FilmChat.sheetTop(media) + 28
          : media.size.height,
      child: widget.child,
    );
  }
}
