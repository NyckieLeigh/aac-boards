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

class _Song {
  final String name;
  final List<String> notes;

  const _Song(this.name, this.notes);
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
  static const _songs = <_Song>[
    _Song('Twinkle Twinkle Little Star', [
      'C4', 'C4', 'G4', 'G4', 'A4', 'A4', 'G4',
      'F4', 'F4', 'E4', 'E4', 'D4', 'D4', 'C4',
      'G4', 'G4', 'F4', 'F4', 'E4', 'E4', 'D4',
      'G4', 'G4', 'F4', 'F4', 'E4', 'E4', 'D4',
      'C4', 'C4', 'G4', 'G4', 'A4', 'A4', 'G4',
      'F4', 'F4', 'E4', 'E4', 'D4', 'D4', 'C4',
    ]),
    _Song('Old MacDonald', [
      'G4', 'G4', 'G4', 'D4', 'E4', 'E4', 'D4', 'B4', 'B4', 'A4', 'A4', 'G4',
      'D4', 'G4', 'G4', 'G4', 'D4', 'E4', 'E4', 'D4', 'B4', 'B4', 'A4', 'A4', 'G4',
    ]),
    _Song('Pop Goes the Weasel', [
      'C4', 'C4', 'D4', 'D4', 'E4', 'G4', 'E4', 'C4', 'G3',
      'C4', 'C4', 'D4', 'D4', 'E4', 'C4', 'G3',
      'C4', 'C4', 'D4', 'D4', 'E4', 'G4', 'E4', 'C4',
      'C5', 'D4', 'F4', 'E4', 'C4', 'C4',
    ]),
    _Song('Mary Had a Little Lamb', [
      'E4', 'D4', 'C4', 'D4', 'E4', 'E4', 'E4',
      'D4', 'D4', 'D4', 'E4', 'G4', 'G4',
      'E4', 'D4', 'C4', 'D4', 'E4', 'E4', 'E4', 'E4',
      'D4', 'D4', 'E4', 'D4', 'C4',
    ]),
    _Song('Row, Row, Row Your Boat', [
      'C4', 'C4', 'C4', 'D4', 'E4',
      'E4', 'D4', 'E4', 'F4', 'G4',
      'C5', 'C5', 'C5', 'G4', 'G4', 'G4', 'E4', 'E4', 'E4', 'C4', 'C4', 'C4',
      'G4', 'F4', 'E4', 'D4', 'C4',
    ]),
    _Song('London Bridge', [
      'G4', 'A4', 'G4', 'F4', 'E4', 'F4', 'G4',
      'D4', 'E4', 'F4',
      'E4', 'F4', 'G4',
      'G4', 'A4', 'G4', 'F4', 'E4', 'F4', 'G4',
      'D4', 'G4', 'E4', 'C4',
    ]),
    _Song('Itsy Bitsy Spider', [
      'G4', 'C5', 'C5', 'C5', 'D5', 'E5', 'E5',
      'E5', 'D5', 'C5', 'D5', 'E5', 'C5',
      'E5', 'E5', 'F5', 'G5',
      'G5', 'F5', 'E5', 'F5', 'G5', 'E5',
    ]),
    _Song('The Wheels on the Bus', [
      'C4', 'F4', 'F4', 'F4', 'A4', 'G4', 'A4', 'C5', 'A4', 'G4', 'F4',
      'C5', 'A4', 'G4', 'F4',
      'G4', 'A4', 'G4', 'F4', 'E4', 'F4',
    ]),
    _Song('Happy Birthday', [
      'G4', 'G4', 'A4', 'G4', 'C5', 'B4',
      'G4', 'G4', 'A4', 'G4', 'D5', 'C5',
      'G4', 'G4', 'G5', 'E5', 'C5', 'B4', 'A4',
      'F5', 'F5', 'E5', 'C5', 'D5', 'C5',
    ]),
    _Song('Jingle Bells', [
      'E4', 'E4', 'E4',
      'E4', 'E4', 'E4',
      'E4', 'G4', 'C4', 'D4', 'E4',
      'F4', 'F4', 'F4', 'F4',
      'F4', 'E4', 'E4', 'E4', 'E4',
      'G4', 'G4', 'F4', 'D4', 'C4',
    ]),
    _Song("If You're Happy and You Know It", [
      'G4', 'G4', 'C5', 'C5', 'C5', 'C5', 'C5', 'C5', 'B4', 'C5', 'D5',
      'G4', 'G4', 'D5', 'D5', 'D5', 'D5', 'D5', 'D5', 'C5', 'D5', 'E5',
      'E5', 'E5',
    ]),
    _Song('Hot Cross Buns', [
      'E4', 'D4', 'C4',
      'E4', 'D4', 'C4',
      'C4', 'C4', 'C4', 'C4', 'D4', 'D4', 'D4', 'D4',
      'E4', 'D4', 'C4',
    ]),
    _Song('Rain, Rain, Go Away', [
      'G4', 'G4', 'E4',
      'G4', 'G4', 'E4',
      'G4', 'A4', 'B4', 'A4',
      'G4', 'E4', 'D4', 'C4',
    ]),
  ];

  static const _pitch = <String, double>{
    'G3': 196.00,
    'C4': 261.63,
    'D4': 293.66,
    'E4': 329.63,
    'F4': 349.23,
    'G4': 392.00,
    'A4': 440.00,
    'B4': 493.88,
    'C5': 523.25,
    'D5': 587.33,
    'E5': 659.25,
    'F5': 698.46,
    'G5': 783.99,
  };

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
  final Map<String, Uint8List> _tones = {};

  Ticker? _ticker;
  Duration _last = Duration.zero;
  double _time = 0;
  int _score = 0;
  int _player = 0;
  _Song? _song;
  bool _done = false;

  int get _left {
    final total = _song?.notes.length ?? 0;
    return total - _score;
  }

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < 4; i++) {
      _players.add(AudioPlayer());
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    for (final player in _players) {
      player.dispose();
    }
    super.dispose();
  }

  void _startSong(_Song song) {
    _ticker?.dispose();
    _song = song;
    _score = 0;
    _done = false;
    _time = 0;
    _last = Duration.zero;
    _bursts.clear();
    _balloons
      ..clear()
      ..addAll(_freshBalloons(math.min(7, song.notes.length)));
    _ticker = createTicker(_onTick)..start();
    setState(() {});
  }

  List<_Balloon> _freshBalloons(int count) {
    return List.generate(count, (i) => _spawn(y: 0.22 + i * 0.11));
  }

  _Balloon _spawn({double? y}) {
    return _Balloon(
      x: 0.14 + _random.nextDouble() * 0.72,
      y: y ?? (1.05 + _random.nextDouble() * 0.3),
      speed: 0.04 + _random.nextDouble() * 0.045,
      size: 34 + _random.nextDouble() * 30,
      color: _colors[_random.nextInt(_colors.length)],
      phase: _random.nextDouble() * math.pi * 2,
    );
  }

  void _onTick(Duration elapsed) {
    if (_song == null) return;
    final dt = (elapsed - _last).inMicroseconds / 1000000;
    _last = elapsed;
    if (dt <= 0 || dt > 0.05) return;
    _time += dt;

    if (!_done) {
      for (var i = 0; i < _balloons.length; i++) {
        _balloons[i].y -= _balloons[i].speed * dt;
        if (_balloons[i].y < -0.28) {
          _balloons[i] = _spawn();
        }
      }
    }

    _bursts.removeWhere((burst) {
      burst.age += dt;
      return burst.age > 0.6;
    });
    if (mounted) setState(() {});
  }

  void _pop(int index, Size size) {
    if (_done || _song == null || _score >= _song!.notes.length) return;
    final balloon = _balloons[index];
    _bursts.add(_Burst(
      at: _center(balloon, size),
      color: balloon.color,
      angles: List.generate(12, (i) => i * math.pi / 6 + _random.nextDouble()),
    ));
    _play(_song!.notes[_score]);
    _score += 1;
    if (_left <= 0) {
      _done = true;
      _balloons.removeAt(index);
    } else if (_left >= 7) {
      _balloons[index] = _spawn();
    } else {
      _balloons.removeAt(index);
    }
    setState(() {});
  }

  Future<void> _play(String note) async {
    final bytes = _tones.putIfAbsent(note, () => _tone(_pitch[note] ?? 440));
    final player = _players[_player % _players.length];
    _player += 1;
    try {
      await player.stop();
      await player.play(BytesSource(bytes, mimeType: 'audio/wav'));
    } catch (_) {}
  }

  Offset _center(_Balloon balloon, Size size) {
    final wobble = math.sin(_time * 1.4 + balloon.phase) * 16;
    return Offset(balloon.x * size.width + wobble, balloon.y * size.height);
  }

  void _handleTap(TapDownDetails details, Size size) {
    if (_done) return;
    final point = details.localPosition;
    for (var i = _balloons.length - 1; i >= 0; i--) {
      final radius = _balloons[i].size * 1.15;
      if ((point - _center(_balloons[i], size)).distance <= radius) {
        _pop(i, size);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_song == null) return _songList();
    return _game();
  }

  Widget _songList() {
    return Scaffold(
      appBar: AppBar(title: const Text('Balloons')),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: _songs.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final song = _songs[index];
          return Material(
            color: const Color(0xFF9AD7FF),
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _startSong(song),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFF1A6FA8), width: 2),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        song.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1A3A5C),
                        ),
                      ),
                    ),
                    Text(
                      '${song.notes.length}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1A3A5C),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _game() {
    final song = _song!;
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                    child: _topBar(song),
                  ),
                  if (_done) _finished(),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _topBar(_Song song) {
    return Material(
      color: Colors.white.withValues(alpha: 0.88),
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () {
                    _ticker?.stop();
                    setState(() => _song = null);
                  },
                  icon: const Icon(Icons.arrow_back),
                  color: const Color(0xFF1A3A5C),
                  tooltip: 'Songs',
                ),
                Expanded(
                  child: Text(
                    song.name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A3A5C),
                      height: 1.1,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _startSong(song),
                  icon: const Icon(Icons.refresh),
                  color: const Color(0xFF1A3A5C),
                  tooltip: 'Restart',
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$_left left',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A3A5C),
                    ),
                  ),
                ),
                Text(
                  '$_score',
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A3A5C),
                    height: 1,
                  ),
                ),
                const Expanded(child: SizedBox()),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _finished() {
    return Center(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Song complete',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1A3A5C),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => _startSong(_song!),
                child: const Text('Play again'),
              ),
              TextButton(
                onPressed: () {
                  _ticker?.stop();
                  setState(() => _song = null);
                },
                child: const Text('Pick a song'),
              ),
            ],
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
      _drawBalloon(
        canvas,
        Offset(balloon.x * size.width + wobble, balloon.y * size.height),
        balloon.size,
        balloon.color,
      );
    }
    for (final burst in bursts) {
      final t = (burst.age / 0.6).clamp(0.0, 1.0);
      final paint = Paint()..color = burst.color.withValues(alpha: 1 - t);
      for (final angle in burst.angles) {
        final dist = 8 + t * 78;
        canvas.drawCircle(
          burst.at + Offset(math.cos(angle), math.sin(angle)) * dist,
          (8 * (1 - t)) + 2,
          paint,
        );
      }
    }
  }

  void _drawBalloon(Canvas canvas, Offset c, double size, Color color) {
    final width = size * 1.7;
    final height = size * 2.15;
    final body = Paint()..color = color;
    canvas.drawOval(Rect.fromCenter(center: c, width: width, height: height), body);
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
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy + height / 2 + 10)
        ..quadraticBezierTo(
          c.dx + 14,
          c.dy + height / 2 + 28,
          c.dx - 2,
          c.dy + height / 2 + 48,
        ),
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
  const seconds = 0.38;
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
    final release = ((count - i) / (rate * 0.14)).clamp(0.0, 1.0);
    final sample = math.sin(2 * math.pi * freq * t) * 0.82 +
        math.sin(2 * math.pi * freq * 2 * t) * 0.18;
    add16((sample * attack * release * 0.4 * 32767).round().clamp(-32767, 32767));
  }
  return bytes.toBytes();
}
