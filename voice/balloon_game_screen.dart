import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import '../services/tts_service.dart';

class BalloonGameScreen extends StatefulWidget {
  const BalloonGameScreen({super.key});

  @override
  State<BalloonGameScreen> createState() => _BalloonGameScreenState();
}

class _Step {
  final String note;
  final int wordId;
  final String word;

  const _Step(this.note, this.wordId, this.word);
}

class _Song {
  final String name;
  final List<_Step> steps;

  const _Song(this.name, this.steps);

  int get length => steps.length;
}

_Song _lyrics(String name, String pattern) {
  final steps = <_Step>[];
  var id = -1;
  var word = '';
  for (final token in pattern.split(RegExp(r'\s+'))) {
    if (token.isEmpty) continue;
    final cut = token.indexOf('*');
    final note = cut == -1 ? token : token.substring(0, cut);
    if (cut != -1) {
      id += 1;
      word = token.substring(cut + 1).replaceAll('_', ' ');
    }
    steps.add(_Step(note, id, word));
  }
  return _Song(name, steps);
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
  static final _songs = <_Song>[
    _lyrics(
      'Twinkle Twinkle Little Star',
      'C4*Twinkle C4 G4*Twinkle G4 A4*little A4 G4*star '
          'F4*How F4*I E4*wonder E4 D4*what D4*you C4*are '
          'G4*Up G4*above F4 F4*the E4*world E4*so D4*high '
          'G4*Like G4*a F4*diamond F4 E4*in E4*the D4*sky '
          'C4*Twinkle C4 G4*Twinkle G4 A4*little A4 G4*star '
          'F4*How F4*I E4*wonder E4 D4*what D4*you C4*are',
    ),
    _lyrics(
      'Old MacDonald',
      'G4*Old G4*MacDonald G4 D4 E4*had E4*a D4*farm '
          'B4*E B4*I A4*E A4*I G4*O '
          'D4*And G4*on G4*that G4*farm D4*he E4*had E4*a D4*cow '
          'B4*E B4*I A4*E A4*I G4*O',
    ),
    _lyrics(
      'Pop Goes the Weasel',
      'C4*All C4*around D4 D4*the E4*cobbler\'s G4 E4 C4*bench G3 '
          'C4*The C4*monkey D4 D4*chased E4*the C4*weasel G3 '
          'C4*The C4*monkey D4 D4*thought E4*twas G4*all E4*in C4*fun '
          'C5*Pop D4*goes F4*the E4*weasel C4 C4',
    ),
    _lyrics(
      'Mary Had a Little Lamb',
      'E4*Mary D4 C4*had D4*a E4*little E4 E4*lamb '
          'D4*little D4 D4*lamb E4*little G4 G4*lamb '
          'E4*Mary D4 C4*had D4*a E4*little E4 E4*lamb E4*its '
          'D4*fleece D4*was E4*white D4*as C4*snow',
    ),
    _lyrics(
      'Row, Row, Row Your Boat',
      'C4*Row C4*row C4*row D4*your E4*boat '
          'E4*Gently D4 E4*down F4*the G4*stream '
          'C5*Merrily C5 C5 G4*merrily G4 G4 E4*merrily E4 E4 C4*merrily C4 C4 '
          'G4*Life F4*is E4*but D4*a C4*dream',
    ),
    _lyrics(
      'London Bridge',
      'G4*London A4 G4*Bridge F4*is E4*falling F4 G4*down '
          'D4*falling E4 F4*down '
          'E4*falling F4 G4*down '
          'G4*London A4 G4*Bridge F4*is E4*falling F4 G4*down '
          'D4*My G4*fair E4*lady C4',
    ),
    _lyrics(
      'Itsy Bitsy Spider',
      'G4*The C5*itsy C5 C5*bitsy D5 E5*spider E5 '
          'E5*went D5*up C5*the D5*water E5 C5*spout '
          'E5*Down E5*came F5*the G5*rain '
          'G5*and F5*washed E5*the F5*spider G5 E5*out',
    ),
    _lyrics(
      'The Wheels on the Bus',
      'C4*The F4*wheels F4*on F4*the A4*bus G4*go A4*round C5 A4*and G4*round F4 '
          'C5*round A4*and G4*round F4 '
          'G4*all A4*through G4*the F4*town E4 F4',
    ),
    _lyrics(
      'Happy Birthday',
      'G4*Happy G4 A4*birthday G4 C5*to B4*you '
          'G4*Happy G4 A4*birthday G4 D5*to C5*you '
          'G4*Happy G4 G5*birthday E5 C5*dear B4*friend A4 '
          'F5*Happy F5 E5*birthday C5 D5*to C5*you',
    ),
    _lyrics(
      'Jingle Bells',
      'E4*Jingle E4 E4*bells '
          'E4*Jingle E4 E4*bells '
          'E4*Jingle G4 C4*all D4*the E4*way '
          'F4*Oh F4*what F4*fun F4*it '
          'F4*is E4*to E4*ride E4*in E4*a '
          'G4*one G4*horse F4*open D4 C4*sleigh',
    ),
    _lyrics(
      "If You're Happy and You Know It",
      'G4*If G4*you\'re C5*happy C5 C5*and C5*you C5*know C5*it B4*clap C5*your D5*hands '
          'G4*If G4*you\'re D5*happy D5 D5*and D5*you D5*know D5*it C5*clap D5*your E5*hands '
          'E5*clap E5*clap',
    ),
    _lyrics(
      'Hot Cross Buns',
      'E4*Hot D4*cross C4*buns '
          'E4*Hot D4*cross C4*buns '
          'C4*One C4*a C4*penny C4 D4*two D4*a D4*penny D4 '
          'E4*Hot D4*cross C4*buns',
    ),
    _lyrics(
      'Rain, Rain, Go Away',
      'G4*Rain G4*rain E4*go '
          'G4*away G4 E4*Come '
          'G4*again A4 B4*another A4 '
          'G4*day E4 D4 C4',
    ),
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
  int _moveTicket = 0;
  int _spokenWordId = -1;
  String _shownWord = '';
  double _floor = 0.9;
  bool _linedUp = false;
  _Song? _song;
  bool _done = false;

  int get _left {
    final total = _song?.length ?? 0;
    return total - _score;
  }

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < 4; i++) {
      _players.add(AudioPlayer());
    }
    _ticker = createTicker(_onTick)..start();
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
    _moveTicket++;
    _song = song;
    _score = 0;
    _done = false;
    _spokenWordId = -1;
    _shownWord = '';
    _linedUp = false;
    _time = 0;
    _last = Duration.zero;
    _bursts.clear();
    _balloons
      ..clear()
      ..addAll(_freshBalloons(math.min(7, song.length)));
    if (mounted) {
      try {
        context.read<TtsService>().stop();
      } catch (_) {}
    }
    if (!(_ticker?.isActive ?? false)) {
      _ticker?.start();
    }
    setState(() {});
  }

  List<_Balloon> _freshBalloons(int count) {
    return List.generate(count, (i) => _spawn(y: _floor - i * 0.012));
  }

  _Balloon _spawn({double? y}) {
    return _Balloon(
      x: 0.14 + _random.nextDouble() * 0.72,
      y: y ?? _floor,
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
    if (_done || _song == null || _score >= _song!.length) return;
    final balloon = _balloons[index];
    final step = _song!.steps[_score];
    _bursts.add(_Burst(
      at: _center(balloon, size),
      color: balloon.color,
      angles: List.generate(12, (i) => i * math.pi / 6 + _random.nextDouble()),
    ));
    _play(step.note);
    if (step.wordId != _spokenWordId) {
      _spokenWordId = step.wordId;
      _shownWord = step.word;
      context.read<TtsService>().speak(step.word);
    }
    _score += 1;
    if (_left <= 0) {
      _done = true;
      _balloons.removeAt(index);
      _playNextSong();
    } else if (_left >= 7) {
      _balloons[index] = _spawn();
    } else {
      _balloons.removeAt(index);
    }
    setState(() {});
  }

  void _playNextSong() {
    final ticket = _moveTicket;
    final current = _song;
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted || ticket != _moveTicket || current == null) return;
      final index = _songs.indexWhere((song) => song.name == current.name);
      final nextIndex = index < 0 ? 0 : (index + 1) % _songs.length;
      _startSong(_songs[nextIndex]);
    });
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
                      '${song.length}',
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
              const border = 160 / 3;
              final floor = ((size.height - border) / size.height).clamp(0.55, 0.98);
              _floor = floor;
              if (!_linedUp && _balloons.isNotEmpty) {
                _linedUp = true;
                for (var i = 0; i < _balloons.length; i++) {
                  _balloons[i].y = floor - i * 0.012;
                }
              }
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
                  if (_shownWord.isNotEmpty)
                    IgnorePointer(
                      child: Align(
                        alignment: const Alignment(0, 0.15),
                        child: Text(
                          _shownWord,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 54,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF1A3A5C),
                            shadows: [
                              Shadow(
                                color: Colors.white.withValues(alpha: 0.9),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                    child: _topBar(song),
                  ),
                  if (_done)
                    Align(
                      alignment: const Alignment(0, 0.45),
                      child: FilledButton(
                        onPressed: () {
                          _moveTicket++;
                          final current = _song;
                          if (current == null) return;
                          final index = _songs.indexWhere((song) => song.name == current.name);
                          final nextIndex = index < 0 ? 0 : (index + 1) % _songs.length;
                          _startSong(_songs[nextIndex]);
                        },
                        child: const Text('Next song'),
                      ),
                    ),
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _BottomBorder(height: border),
                  ),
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
                    _moveTicket++;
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
}

class _BottomBorder extends StatelessWidget {
  final double height;

  const _BottomBorder({required this.height});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: const CustomPaint(painter: _BorderPainter()),
      ),
    );
  }
}

class _BorderPainter extends CustomPainter {
  const _BorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3E7EBE), Color(0xFF16365F)],
        ).createShader(rect),
    );
    canvas.drawLine(
      const Offset(0, 1.2),
      Offset(size.width, 1.2),
      Paint()
        ..color = const Color(0xFFFFF3CC)
        ..strokeWidth = 2.4,
    );
    canvas.drawLine(
      const Offset(0, 5),
      Offset(size.width, 5),
      Paint()
        ..color = const Color(0xFFB9DFFF)
        ..strokeWidth = 1.2,
    );
    final dot = Paint()..color = const Color(0xFFFFF6D8);
    final y = size.height * 0.62;
    for (var x = 16.0; x < size.width; x += 26) {
      canvas.drawCircle(Offset(x, y), 2.1, dot);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
