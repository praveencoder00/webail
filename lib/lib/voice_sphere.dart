import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:mailmind/app_theme.dart';


enum VoiceMode { idle, listening, thinking, speaking }

/// 3D particle sphere that reacts like an AI voice detector.
/// Replace the simulated `_target` level with real microphone amplitude (0..1)
/// from a plugin such as `record` or `flutter_sound` to make it react to live audio.
class VoiceSphere extends StatefulWidget {
  final VoiceMode mode;
  final double size;
  final VoidCallback onTap;
  const VoiceSphere({super.key, required this.mode, required this.onTap, this.size = 300});
  @override
  State<VoiceSphere> createState() => _VoiceSphereState();
}

class _VoiceSphereState extends State<VoiceSphere> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _rnd = Random();
  double _t = 0, _level = 0, _ang = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  double get _target => switch (widget.mode) {
        VoiceMode.listening => .35 + .3 * sin(_t * 7) * sin(_t * 2.3) + .15 * _rnd.nextDouble(),
        VoiceMode.speaking => .4 + .35 * sin(_t * 9).abs() * sin(_t * 3.1),
        _ => .05 + .03 * sin(_t * 1.5),
      };

  void _tick(Duration d) {
    _t = d.inMicroseconds / 1e6;
    _level += (_target.clamp(0.0, 1.0) - _level) * .12;
    _ang += widget.mode == VoiceMode.thinking ? .035 : .006;
    setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: widget.onTap,
        child: CustomPaint(size: Size.square(widget.size), painter: _SpherePainter(_t, _level, _ang, widget.mode)),
      );
}

class _SpherePainter extends CustomPainter {
  final double t, level, ang;
  final VoiceMode mode;
  _SpherePainter(this.t, this.level, this.ang, this.mode);

  static const n = 520;
  static final pts = List.generate(n, (i) {
    final y = 1 - 2 * (i + .5) / n, r = sqrt(1 - y * y), th = i * 2.399963;
    return [cos(th) * r, y, sin(th) * r, Random(i).nextDouble() * 6.283];
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final R = size.width * .275;
    canvas.drawCircle(
      c,
      size.width * .46,
      Paint()..shader = RadialGradient(colors: [MM.ac.withAlpha(mode == VoiceMode.idle ? 34 : 68), Colors.transparent]).createShader(Rect.fromCircle(center: c, radius: size.width * .46)),
    );
    final ca = cos(ang), sa = sin(ang), ct = cos(.35), st = sin(.35);
    final proj = <List<double>>[];
    for (final p in pts) {
      final bump = 1 + level * .45 * sin(p[3] * 3 + t * 8 + p[1] * 5) + (mode == VoiceMode.thinking ? .07 * sin(t * 6 + p[3]) : 0);
      final x = p[0] * bump, y = p[1] * bump, z = p[2] * bump;
      final x1 = x * ca + z * sa, z1 = -x * sa + z * ca;
      proj.add([c.dx + x1 * R, c.dy + (y * ct - z1 * st) * R, y * st + z1 * ct]);
    }
    proj.sort((a, b) => a[2].compareTo(b[2]));
    final paint = Paint();
    for (final p in proj) {
      final d = (p[2] + 1) / 2;
      paint.color = (mode == VoiceMode.speaking || d > .6 ? MM.ac2 : MM.ac).withAlpha((255 * (.25 + .75 * d)).round());
      canvas.drawCircle(Offset(p[0], p[1]), 1.4 + 2.2 * d + level * 1.5, paint);
    }
    for (var k = 0; k < 3; k++) {
      canvas.drawCircle(
        c,
        R + 30 + k * 18 + level * 40 * (k + 1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = MM.ac.withAlpha((255 * (.25 - k * .07)).round()),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpherePainter old) => true;
}
