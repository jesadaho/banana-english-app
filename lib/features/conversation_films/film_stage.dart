import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'canvas2d.dart';
import 'conversation_film.dart';

/// Where the scene is, and what is drawn of it.
class FilmFrame extends ChangeNotifier {
  double t = 0, tap = -1, end = -1, kept = -1;

  /// Set when a drawing failed, so the screen can move on without it.
  bool broken = false;

  void show() => notifyListeners();
}

/// How the 1080 × 1920 scene sits in a box.
@immutable
class FilmFit {
  const FilmFit(this.scale, this.offset);

  /// Fills a phone screen (cutting the sides); on a wide screen the scene is
  /// a phone-shaped column in the middle.
  factory FilmFit.screen(Size size) {
    const w = ConversationFilm.width, h = ConversationFilm.height;
    final scale = size.aspectRatio > w / h
        ? size.height / h
        : math.max(size.width / w, size.height / h);
    return FilmFit(scale,
        Offset((size.width - w * scale) / 2, (size.height - h * scale) / 2));
  }

  final double scale;
  final Offset offset;

  Offset toScene(Offset p) => (p - offset) / scale;
}

/// Keeps a film and its chat the shape of a phone: on an iPad or a wide window
/// they are a column in the middle, with black beside it. What is inside sees
/// the column as the whole screen.
class FilmPhoneFrame extends StatelessWidget {
  const FilmPhoneFrame({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = math.min(
      media.size.width,
      media.size.height * ConversationFilm.width / ConversationFilm.height,
    );
    final framed = width < media.size.width - 1;
    final column = MediaQuery(
      data:
          framed ? media.copyWith(size: Size(width, media.size.height)) : media,
      child: Center(
        child: SizedBox(
          width: framed ? width : media.size.width,
          height: media.size.height,
          child: ClipRect(child: Builder(builder: builder)),
        ),
      ),
    );
    if (!framed) return column;
    // The clock is over the black.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(color: Colors.black, child: column),
    );
  }
}

class FilmPainter extends CustomPainter {
  FilmPainter(this.film, this.frame, this.fit) : super(repaint: frame);

  final ConversationFilm film;
  final FilmFrame frame;
  final FilmFit fit;

  @override
  void paint(Canvas canvas, Size size) {
    if (frame.broken) return;
    final depth = canvas.getSaveCount();
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(fit.offset.dx, fit.offset.dy)
      ..scale(fit.scale)
      ..clipRect(const Rect.fromLTWH(
          0, 0, ConversationFilm.width, ConversationFilm.height));
    try {
      film.paint(canvas,
          t: frame.t, tap: frame.tap, end: frame.end, kept: frame.kept);
    } catch (e, st) {
      frame.broken = true;
      FlutterError.reportError(FlutterErrorDetails(
          exception: e, stack: st, library: 'conversation film ${film.name}'));
    }
    canvas.restoreToCount(depth);
  }

  @override
  bool shouldRepaint(FilmPainter old) =>
      old.film != film ||
      old.frame != frame ||
      old.fit.scale != fit.scale ||
      old.fit.offset != fit.offset;
}

/// The whole scene on a full screen.
class FilmScreenStage extends StatelessWidget {
  const FilmScreenStage({
    super.key,
    required this.film,
    required this.frame,
    this.onTap,
  });

  final ConversationFilm film;
  final FilmFrame frame;

  /// Called with the place in the scene.
  final ValueChanged<Offset>? onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final fit = FilmFit.screen(box.biggest);
        ConversationFilm.setSharpness(
            fit.scale * MediaQuery.devicePixelRatioOf(context));
        // Cards at the top of an ending stay below the notch.
        setFilmTop(math.max(
            0, MediaQuery.viewPaddingOf(context).top / fit.scale - 50));
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: onTap == null
              ? null
              : (d) => onTap!(fit.toScene(d.localPosition)),
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: FilmPainter(film, frame, fit),
            ),
          ),
        );
      },
    );
  }
}
