import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'classroom_paint.dart';
import 'teacher_b_paint.dart';

const _restArmL = [0.2, 0.12, 0.0];
const _restArmR = [0.2, 0.12, 0.0];

const _moods = <String, Map<String, Object>>{
  'idle': {},
  'wave': {
    'armR': [1.5, 1.4, 0.0],
    'headTilt': -0.12,
  },
  'openR': {
    'armR': [0.75, 1.45, 0.1],
    'headTilt': 0.1,
    'bend': 0.03,
    'lookX': 0.4,
  },
  'openL': {
    'armL': [0.75, 1.45, 0.1],
    'headTilt': -0.12,
    'bend': -0.03,
    'lookX': -0.4,
  },
  'both': {
    'armL': [0.8, 1.4, 0.1],
    'armR': [0.8, 1.4, 0.1],
    'crouch': -4.0,
  },
  'listen': {
    'armR': [1.5, 1.6, 0.1],
    'headTilt': 0.24,
    'bend': 0.07,
    'lookX': 0.2,
  },
  'think': {
    'armR': [1.3, 1.95, 0.0],
    'headTilt': -0.2,
    'lookX': 0.5,
    'lookY': -0.8,
  },
  'ask': {
    'armL': [0.55, 1.15, 0.3],
    'armR': [0.55, 1.15, 0.3],
    'headTilt': 0.2,
  },
  'yay': {
    'armL': [0.8, 1.95, 0.0],
    'armR': [0.8, 1.95, 0.0],
    'happy': 1.0,
    'crouch': -10.0,
  },
  'combo': {
    'armL': [1.05, 2.15, 0.0],
    'armR': [1.05, 2.15, 0.0],
    'happy': 1.0,
    'crouch': -22.0,
  },
  'thumb': {
    'armR': [0.75, 1.95, 0.0],
    'headTilt': -0.1,
    'happy': 1.0,
  },
  'kind': {
    'armL': [0.6, 1.3, 0.2],
    'headTilt': 0.18,
    'bend': 0.04,
  },
};

const _hands = <String, List<String>>{
  'wave': ['mitt', 'open'],
  'openR': ['mitt', 'open'],
  'openL': ['open', 'mitt'],
  'both': ['open', 'open'],
  'listen': ['mitt', 'open'],
  'think': ['mitt', 'point'],
  'ask': ['open', 'open'],
  'yay': ['up', 'up'],
  'combo': ['up', 'up'],
  'thumb': ['mitt', 'up'],
  'kind': ['open', 'mitt'],
};

/// Native Flutter classroom teacher, driven by the same moods as the WebView room.
class FlutterTeacherRoom extends StatefulWidget {
  const FlutterTeacherRoom({
    super.key,
    required this.mood,
    this.mouth = 0,
    this.autoIdle = false,
  });

  final String mood;
  final double mouth;

  /// When true, wave for 2.4s then idle fidgets, matching the studio room.
  final bool autoIdle;

  @override
  State<FlutterTeacherRoom> createState() => _FlutterTeacherRoomState();
}

class _FlutterTeacherRoomState extends State<FlutterTeacherRoom>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _random = math.Random();
  ui.Picture? _room;
  double _started = 0;
  double _last = 0;
  String _requested = 'wave';
  String _mood = 'wave';
  double _moodAt = 0;
  double _blinkAt = 1.4;
  double _blink = 0;
  String? _fidget;
  double _fidgetUntil = 0;
  double _nextFidget = 3.2;
  double _crouch = 0;
  double _hipX = 0;
  double _bend = 0;
  double _headTilt = 0;
  double _lookX = 0;
  double _lookY = 0;
  double _happy = 0;
  List<double> _armL = [..._restArmL];
  List<double> _armR = [..._restArmR];
  double _t = 0;

  @override
  void initState() {
    super.initState();
    _requested = widget.mood;
    _mood = widget.mood;
    _ticker = createTicker(_onTick)..start();
    _cacheRoom();
  }

  @override
  void didUpdateWidget(covariant FlutterTeacherRoom oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.mood != oldWidget.mood) _requested = widget.mood;
  }

  Future<void> _cacheRoom() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    paintClassroom(canvas);
    final picture = recorder.endRecording();
    if (!mounted) return;
    setState(() => _room = picture);
  }

  void _onTick(Duration elapsed) {
    final now = elapsed.inMicroseconds / 1e6;
    if (_started == 0) {
      _started = now;
      _last = now;
    }
    final t = now - _started;
    final dt = math.min(0.05, now - _last);
    _last = now;
    var requested = widget.autoIdle ? _requested : widget.mood;
    if (widget.autoIdle && t > 2.4 && requested == 'wave') {
      requested = 'idle';
      _requested = 'idle';
    }

    var shown = requested;
    if (widget.autoIdle && requested == 'idle' && widget.mouth < 0.05) {
      if (_fidget != null && t < _fidgetUntil) {
        shown = _fidget!;
      } else {
        _fidget = null;
        if (t > _nextFidget) {
          const beats = ['openR', 'openL', 'both'];
          _fidget = beats[_random.nextInt(beats.length)];
          _fidgetUntil = t + 1.15;
          _nextFidget = _fidgetUntil + 2.4 + _random.nextDouble() * 2.2;
          shown = _fidget!;
        }
      }
    } else {
      _fidget = null;
    }
    if (_moods.containsKey(shown) && shown != _mood) {
      _mood = shown;
      _moodAt = t;
    }

    final age = math.max(0.0, t - _moodAt);
    final spec = _moods[_mood] ?? const <String, Object>{};
    var crouch = (spec['crouch'] as num?)?.toDouble() ?? 0;
    var hipX = 0.0;
    var bend = (spec['bend'] as num?)?.toDouble() ?? 0;
    var headTilt = (spec['headTilt'] as num?)?.toDouble() ?? 0;
    final lookX = (spec['lookX'] as num?)?.toDouble() ?? 0;
    final lookY = (spec['lookY'] as num?)?.toDouble() ?? 0;
    final happy = (spec['happy'] as num?)?.toDouble() ?? 0;
    var armL = List<double>.from((spec['armL'] as List?)?.cast<num>().map((n) => n.toDouble()) ?? _restArmL);
    var armR = List<double>.from((spec['armR'] as List?)?.cast<num>().map((n) => n.toDouble()) ?? _restArmR);
    crouch += 1.6 * math.sin(t * 2.1) - widget.mouth * 3;
    hipX += 3 * math.sin(t * 0.9);
    bend += 0.012 * math.sin(t * 1.1);
    headTilt += 0.04 * math.sin(t * 1.7);
    if (_mood == 'wave') {
      armR = [armR[0], armR[1] + 0.34 * math.sin(t * 12), armR[2]];
    }
    if (_mood == 'listen') crouch += 4 * math.max(0, math.sin(t * 3.4));
    if (_mood == 'yay') crouch -= 10 * math.sin(age * 6).abs() * math.exp(-age * 0.9);
    if (_mood == 'combo') crouch -= 18 * math.sin(age * 7).abs() * math.exp(-age * 0.55);

    double follow(double current, double goal) =>
        current + (goal - current) * math.min(1, dt * 10);
    _crouch = follow(_crouch, crouch);
    _hipX = follow(_hipX, hipX);
    _bend = follow(_bend, bend);
    _headTilt = follow(_headTilt, headTilt);
    _lookX = follow(_lookX, lookX);
    _lookY = follow(_lookY, lookY);
    _happy = follow(_happy, happy);
    _armL = [for (var i = 0; i < 3; i++) follow(_armL[i], armL[i])];
    _armR = [for (var i = 0; i < 3; i++) follow(_armR[i], armR[i])];
    if (t > _blinkAt + 0.16) _blinkAt = t + 1.6 + _random.nextDouble() * 2.4;
    _blink = t > _blinkAt
        ? math.sin(math.max(0, math.min(1, (t - _blinkAt) / 0.16)) * math.pi)
        : 0;
    _t = t;
    setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hands = _hands[_mood] ?? const ['mitt', 'mitt'];
    final faceMood = _mood == 'combo' ? 'yay' : _mood;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite ? constraints.maxWidth : 1084.0;
        final height = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : width * 680 / 1084;
        return ClipRect(
          child: CustomPaint(
          size: Size(width, height),
          painter: _TeacherRoomPainter(
            room: _room,
            pose: TeacherBPose(
              mood: faceMood,
              age: math.max(0, _t - _moodAt),
              time: _t,
              crouch: _crouch,
              hipX: _hipX,
              bend: _bend,
              headTilt: _headTilt,
              lookX: _lookX,
              lookY: _lookY,
              happy: _happy,
              armL: _armL,
              armR: _armR,
              mouth: widget.mouth,
              blink: _blink,
              handL: hands[0],
              handR: hands[1],
            ),
            markMood: _mood == 'combo' ? 'yay' : _mood,
          ),
          child: const SizedBox.expand(),
        ),
        );
      },
    );
  }
}

class _TeacherRoomPainter extends CustomPainter {
  _TeacherRoomPainter({
    required this.room,
    required this.pose,
    required this.markMood,
  });

  final ui.Picture? room;
  final TeacherBPose pose;
  final String markMood;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 1084, size.height / 680);
    final dx = (size.width - 1084 * scale) / 2;
    final dy = (size.height - 680 * scale) / 2;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(dx, dy);
    canvas.scale(scale);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 1084, 680), Paint()..color = const Color(0xFFF7EBCF));
    final picture = room;
    if (picture != null) {
      canvas.save();
      canvas.translate(-58, -40);
      canvas.saveLayer(
        const Rect.fromLTWH(0, 0, 1200, 760),
        Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: 1.6, sigmaY: 1.6),
      );
      canvas.drawPicture(picture);
      canvas.restore();
      canvas.restore();
    }
    paintTeacherB(canvas, pose);
    paintLessonMarks(canvas, markMood, pose.age, pose.time);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TeacherRoomPainter oldDelegate) => true;
}
