import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class BalloonGameScreen extends StatefulWidget {
  const BalloonGameScreen({super.key});

  @override
  State<BalloonGameScreen> createState() => _BalloonGameScreenState();
}

class _Balloon {
  double x;
  double y;
  double speed;
  double size;
  Color color;
  double phase;

  _Balloon({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
    required this.color,
    required this.phase,
  });
}

class _Burst {
  final Offset at;
  final Color color;
  final List<double> angles;
  double age = 0;

  _Burst({required this.at, required this.color, required this.angles});
}

class _BalloonGameScreenState extends State<BalloonGameScreen>
    with SingleTickerProviderStateMixin {
  static const _melody = <double>[
    523.25,
    659.25,
    783.99,
    880.00,
    783.99,
    659.25,
    587.33,
    523.25,
    587.33,
    659.25,
    783.99,
    659.25,
  ];

  static const _colors = <Color>[
    Color(0xFFFF5A7A),
    Color(0xFFFF9F1C),
    Color(0xFFFFD23F),
    Color(0xFF6BCB77),
    Color(0xFF4D96FF),
    Color(0xFFB983FF),
    Color(0xFFFF7AD9),
    Color(0xFF2EC4B6),
  ];

  final _random = math.Random();
  final List<_Balloon> _balloons = [];
  final List<_Burst> _bursts = [];
  final List<AudioPlayer> _players = [];
  final List<Uint8List> _notes = [];

  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _time = 0;
  int _score = 0;
  int _note = 0;
  int _player = 0;

  @override
  void initState() {
    super.initState();
    for (final freq in _melody) {
      _notes.add(_tone(freq));
    }
    for (var i = 0; i < 4; i++) {
      _players.add(AudioPlayer());
    }
    _balloons.addAll(_freshBalloons());
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    for (final player in _players) {
      player.dispose();
    }
    super.dispose();
  }

  List<_Balloon> _freshBalloons() {
    return List.generate(8, (i) {
      return _spawn(y: 0.15 + i * 0.12);
    });
  }

  _Balloon _spawn({double? y}) {
    return _Balloon(
      x: 0.12 + _random.nextDouble() * 0.76,
      y: y ?? (1.05 + _random.nextDouble() * 0.35),
      speed: 0.045 + _random.nextDouble() * 0.055,
      size: 36 + _random.nextDouble() * 34,
      color: _colors[_random.nextInt(_colors.length)],
      phase: _random.nextDouble() * math.pi * 2,
    );
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1000000;
    _last = elapsed;
    if (dt <= 0 || dt > 0.05) return;
    _time += dt;

    for (var i = 0; i < _balloons.length; i++) {
      final balloon = _balloons[i];
      balloon.y -= balloon.speed * dt;
      if (balloon.y < -0.28) {
        _balloons[i] = _spawn();
      }
    }

    _bursts.removeWhere((burst) {
      burst.age += dt;
      return burst.age > 0.6;
    });

    if (mounted) setState(() {});
  }

  void _pop(int index, Size size) {
    final balloon = _balloons[index];
    final at = _center(balloon, size);
    _bursts.add(_Burst(
      at: at,
      color: balloon.color,
      angles: List.generate(12, (i) => i * math.pi / 6 + _random.nextDouble()),
    ));
    _balloons[index] = _spawn();
    _score += 1;
    _playNext();
    setState(() {});
  }

  Future<void> _playNext() async {
    if (_notes.isEmpty || _players.isEmpty) return;
    final bytes = _notes[_note % _notes.length];
    _note += 1;
    final player = _players[_player % _players.length];
    _player += 1;
    try {
      await player.stop();
      await player.play(BytesSource(bytes, mimeType: 'audio/wav'));
    } catch (_) {}
  }

  void _restart() {
    setState(() {
      _score = 0;
      _note = 0;
      _bursts.clear();
      _balloons
        ..clear()
        ..addAll(_freshBalloons());
    });
  }

  Offset _center(_Balloon balloon, Size size) {
    final wobble = math.sin(_time * 1.4 + balloon.phase) * 16;
    return Offset(
      balloon.x * size.width + wobble,
      balloon.y * size.height,
    );
  }

  void _handleTap(TapDownDetails details, Size size) {
    final point = details.localPosition;
    for (var i = _balloons.length - 1; i >= 0; i--) {
      final center = _center(_balloons[i], size);
      final radius = _balloons[i].size * 1.15;
      if ((point - center).distance <= radius) {
        _pop(i, size);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF8ECAFF),
              Color(0xFFD7F3FF),
              Color(0xFFFFF6D8),
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              return Stack(
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (details) => _handleTap(details, size),
                    child: CustomPaint(
                      size: size,
                      painter: _SkyPainter(
                        balloons: _balloons,
                        bursts: _bursts,
                        time: _time,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    top: 4,
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back),
                      iconSize: 32,
                      color: const Color(0xFF1A3A5C),
                      tooltip: 'Back',
                    ),
                  ),
                  Positioned(
                    top: 12,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Text(
                        '$_score',
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1A3A5C),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 4,
                    child: IconButton(
                      onPressed: _restart,
                      icon: const Icon(Icons.refresh),
                      iconSize: 32,
                      color: const Color(0xFF1A3A5C),
                      tooltip: 'Restart',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SkyPainter extends CustomPainter {
  final List<_Balloon> balloons;
  final List<_Burst> bursts;
  final double time;

  _SkyPainter({
    required this.balloons,
    required this.bursts,
    required this.time,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final balloon in balloons) {
      final wobble = math.sin(time * 1.4 + balloon.phase) * 16;
      final c = Offset(
        balloon.x * size.width + wobble,
        balloon.y * size.height,
      );
      _drawBalloon(canvas, c, balloon.size, balloon.color);
    }

    for (final burst in bursts) {
      final t = (burst.age / 0.6).clamp(0.0, 1.0);
      final paint = Paint()..color = burst.color.withValues(alpha: 1 - t);
      for (final angle in burst.angles) {
        final dist = 8 + t * 78;
        final p = burst.at + Offset(math.cos(angle), math.sin(angle)) * dist;
        canvas.drawCircle(p, (8 * (1 - t)) + 2, paint);
      }
    }
  }

  void _drawBalloon(Canvas canvas, Offset c, double size, Color color) {
    final width = size * 1.7;
    final height = size * 2.15;
    final body = Paint()..color = color;
    canvas.drawOval(
      Rect.fromCenter(center: c, width: width, height: height),
      body,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: c.translate(-width * 0.18, -height * 0.18),
        width: width * 0.22,
        height: height * 0.26,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
    final knot = Path()
      ..moveTo(c.dx, c.dy + height / 2 - 2)
      ..lineTo(c.dx - 6, c.dy + height / 2 + 10)
      ..lineTo(c.dx + 6, c.dy + height / 2 + 10)
      ..close();
    canvas.drawPath(knot, body);
    final string = Path()
      ..moveTo(c.dx, c.dy + height / 2 + 10)
      ..quadraticBezierTo(
        c.dx + 14,
        c.dy + height / 2 + 28,
        c.dx - 2,
        c.dy + height / 2 + 48,
      );
    canvas.drawPath(
      string,
      Paint()
        ..color = const Color(0xFF2A241C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SkyPainter oldDelegate) => true;
}

Uint8List _tone(double freq) {
  const rate = 22050;
  const seconds = 0.42;
  final count = (rate * seconds).round();
  final dataSize = count * 2;
  final bytes = BytesBuilder();

  void addString(String value) => bytes.add(value.codeUnits);
  void add32(int value) {
    final data = ByteData(4)..setUint32(0, value, Endian.little);
    bytes.add(data.buffer.asUint8List());
  }

  void add16(int value) {
    final data = ByteData(2)..setUint16(0, value, Endian.little);
    bytes.add(data.buffer.asUint8List());
  }

  addString('RIFF');
  add32(36 + dataSize);
  addString('WAVE');
  addString('fmt ');
  add32(16);
  add16(1);
  add16(1);
  add32(rate);
  add32(rate * 2);
  add16(2);
  add16(16);
  addString('data');
  add32(dataSize);

  for (var i = 0; i < count; i++) {
    final t = i / rate;
    final attack = (i / (rate * 0.02)).clamp(0.0, 1.0);
    final release = ((count - i) / (rate * 0.16)).clamp(0.0, 1.0);
    final env = attack * release;
    final sample = math.sin(2 * math.pi * freq * t) * 0.82 +
        math.sin(2 * math.pi * freq * 2 * t) * 0.18;
    add16((sample * env * 0.4 * 32767).round().clamp(-32767, 32767));
  }
  return bytes.toBytes();
}
