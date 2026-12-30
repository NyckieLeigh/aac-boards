import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class SpellingGameScreen extends StatefulWidget {
  const SpellingGameScreen({super.key});

  @override
  State<SpellingGameScreen> createState() => _SpellingGameScreenState();
}

class _SpellWord {
  final String text;
  final Color color;

  const _SpellWord(this.text, this.color);

  String get letters => text.toUpperCase();
}

class _LetterBalloon {
  String letter;
  double x;
  double y;
  double speed;
  double size;
  Color color;
  double phase;
  bool wrong = false;

  _LetterBalloon({
    required this.letter,
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
    required this.color,
    required this.phase,
  });
}

class _SpellingGameScreenState extends State<SpellingGameScreen>
    with SingleTickerProviderStateMixin {
  static const _words = <_SpellWord>[
    _SpellWord('cat', Color(0xFFFF9F1C)),
    _SpellWord('dog', Color(0xFFC47A3A)),
    _SpellWord('sun', Color(0xFFFFD23F)),
    _SpellWord('ball', Color(0xFFFF5A7A)),
    _SpellWord('hat', Color(0xFFB983FF)),
    _SpellWord('bus', Color(0xFFFFD23F)),
    _SpellWord('cup', Color(0xFF4D96FF)),
    _SpellWord('pig', Color(0xFFFF7AD9)),
    _SpellWord('bee', Color(0xFFFFD23F)),
    _SpellWord('car', Color(0xFF4D96FF)),
  ];

  static const _balloonColors = <Color>[
    Color(0xFFFF5A7A),
    Color(0xFFFF9F1C),
    Color(0xFF6BCB77),
    Color(0xFF4D96FF),
    Color(0xFFB983FF),
    Color(0xFF2EC4B6),
  ];

  final _random = math.Random();
  final List<AudioPlayer> _players = [];
  final List<_LetterBalloon> _balloons = [];
  late final Uint8List _yesSound;
  late final Uint8List _noSound;
  Ticker? _ticker;

  String _mode = 'menu';
  int _stars = 0;
  int _wordIndex = 0;
  int _place = 0;
  bool _celebrating = false;
  int _advanceTicket = 0;
  final List<String?> _built = [];
  List<String> _pool = [];

  _SpellWord get _word => _words[_wordIndex % _words.length];

  @override
  void initState() {
    super.initState();
    _yesSound = _tone(659.25, 0.18, 0.45);
    _noSound = _tone(196.0, 0.16, 0.18);
    for (var i = 0; i < 3; i++) {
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

  void _choose(String mode) {
    setState(() {
      _mode = mode;
      _wordIndex = 0;
      _startWord();
    });
  }

  void _startWord() {
    _advanceTicket++;
    _place = 0;
    _celebrating = false;
    _built
      ..clear()
      ..addAll(List<String?>.filled(_word.letters.length, null));
    final letters = _word.letters.split('');
    _pool = List<String>.from(letters)..shuffle(_random);
    if (_pool.join() == _word.letters && _pool.length > 1) {
      final first = _pool.removeAt(0);
      _pool.add(first);
    }
    _balloons
      ..clear()
      ..addAll(List.generate(6, (i) => _spawn(y: 0.92 - i * 0.12)));
  }

  void _nextWord() {
    if (!_celebrating) return;
    _wordIndex += 1;
    _stars += 1;
    _startWord();
    setState(() {});
  }

  void _scheduleNext() {
    final ticket = _advanceTicket;
    Future.delayed(const Duration(milliseconds: 1100), () {
      if (!mounted || ticket != _advanceTicket || !_celebrating) return;
      _nextWord();
    });
  }

  void _correct() {
    _play(_yesSound);
    _place += 1;
    if (_place >= _word.letters.length) {
      _celebrating = true;
      _scheduleNext();
    }
  }

  void _wrong() => _play(_noSound);

  _LetterBalloon _spawn({double? y}) {
    final needed = _place < _word.letters.length ? _word.letters[_place] : 'A';
    final useNeeded = _random.nextDouble() < 0.45;
    final letter = useNeeded
        ? needed
        : String.fromCharCode(65 + _random.nextInt(26));
    return _LetterBalloon(
      letter: letter,
      x: 0.12 + _random.nextDouble() * 0.76,
      y: y ?? 1.05,
      speed: 0.07 + _random.nextDouble() * 0.05,
      size: 46 + _random.nextDouble() * 16,
      color: _balloonColors[_random.nextInt(_balloonColors.length)],
      phase: _random.nextDouble() * math.pi * 2,
    );
  }

  void _onTick(Duration elapsed) {
    if (_mode != 'balloons' || _celebrating) return;
    const dt = 1 / 60;
    for (var i = 0; i < _balloons.length; i++) {
      _balloons[i].y -= _balloons[i].speed * dt;
      if (_balloons[i].y < -0.25) {
        _balloons[i] = _spawn();
      }
    }
    if (mounted) setState(() {});
  }

  void _popBalloon(int index) {
    if (_celebrating || _mode != 'balloons') return;
    final balloon = _balloons[index];
    final needed = _word.letters[_place];
    if (balloon.letter == needed) {
      _built[_place] = needed;
      _correct();
    } else {
      _wrong();
    }
    if (!_celebrating) {
      _balloons[index] = _spawn();
    }
    setState(() {});
  }

  void _tapPoolLetter(int index) {
    if (_celebrating || _mode != 'builder' || index >= _pool.length) return;
    final letter = _pool[index];
    if (letter == _word.letters[_place]) {
      _built[_place] = letter;
      _pool.removeAt(index);
      _correct();
    } else {
      _wrong();
    }
    setState(() {});
  }

  int _player = 0;
  Future<void> _play(Uint8List bytes) async {
    final player = _players[_player % _players.length];
    _player += 1;
    try {
      await player.stop();
      await player.play(BytesSource(bytes, mimeType: 'audio/wav'));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return switch (_mode) {
      'balloons' => _balloonMode(),
      'builder' => _builderMode(),
      _ => _menu(),
    };
  }

  Widget _menu() {
    return Scaffold(
      appBar: AppBar(title: const Text('Spelling')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _starRow(),
            const SizedBox(height: 18),
            Expanded(
              child: _ModeButton(
                color: const Color(0xFF9AD7FF),
                edge: const Color(0xFF1A6FA8),
                title: 'Balloon Letters',
                subtitle: 'Pop the letters in order',
                onTap: () => _choose('balloons'),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: _ModeButton(
                color: const Color(0xFFFFE08A),
                edge: const Color(0xFFE09020),
                title: 'Word Builder',
                subtitle: 'Tap the letters to spell',
                onTap: () => _choose('builder'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _balloonMode() {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF8ECAFF), Color(0xFFFFF6D8)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _playHeader('Balloon Letters'),
              _wordBanner(),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final size = Size(constraints.maxWidth, constraints.maxHeight);
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (details) {
                        final point = details.localPosition;
                        for (var i = _balloons.length - 1; i >= 0; i--) {
                          final balloon = _balloons[i];
                          final center = Offset(
                            balloon.x * size.width +
                                math.sin(balloon.phase) * 8,
                            balloon.y * size.height,
                          );
                          if ((point - center).distance <= balloon.size) {
                            _popBalloon(i);
                            return;
                          }
                        }
                      },
                      child: CustomPaint(
                        size: size,
                        painter: _LetterSkyPainter(balloons: _balloons),
                      ),
                    );
                  },
                ),
              ),
              if (_celebrating) _cheer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _builderMode() {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            children: [
              _playHeader('Word Builder'),
              const SizedBox(height: 8),
              SizedBox(
                height: 140,
                child: _Picture(word: _word),
              ),
              const SizedBox(height: 12),
              _slots(),
              const Spacer(),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 0; i < _pool.length; i++)
                    _LetterButton(
                      letter: _pool[i],
                      onTap: () => _tapPoolLetter(i),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (_celebrating) _cheer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _playHeader(String title) {
    return Row(
      children: [
        IconButton(
          onPressed: () => setState(() => _mode = 'menu'),
          icon: const Icon(Icons.arrow_back),
          color: const Color(0xFF1A3A5C),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1A3A5C),
            ),
          ),
        ),
        _starRow(),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _starRow() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star, color: Color(0xFFFFB703), size: 32),
        Text(
          '$_stars',
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1A3A5C),
          ),
        ),
      ],
    );
  }

  Widget _wordBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        children: [
          Text(
            _word.letters,
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w900,
              letterSpacing: 6,
              color: Color(0xFF1A3A5C),
            ),
          ),
          const SizedBox(height: 6),
          _slots(),
        ],
      ),
    );
  }

  Widget _slots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < _built.length; i++)
          Container(
            width: 58,
            height: 64,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _built[i] == null ? Colors.white : const Color(0xFF6BCB77),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: i == _place && !_celebrating
                    ? const Color(0xFF1A6FA8)
                    : const Color(0xFFC4A46A),
                width: 3,
              ),
            ),
            child: Text(
              _built[i] ?? '',
              style: const TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );
  }

  Widget _cheer() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: FilledButton(
        onPressed: _nextWord,
        child: Text('Yes! ${_word.letters}'),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final Color color;
  final Color edge;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ModeButton({
    required this.color,
    required this.edge,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: edge, width: 4),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1A3A5C),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF3E5670),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LetterButton extends StatelessWidget {
  final String letter;
  final VoidCallback onTap;

  const _LetterButton({required this.letter, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF4D96FF),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: 76,
          height: 76,
          child: Center(
            child: Text(
              letter,
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Picture extends StatelessWidget {
  final _SpellWord word;

  const _Picture({required this.word});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ThingPainter(word.text),
      child: const SizedBox.expand(),
    );
  }
}

class _ThingPainter extends CustomPainter {
  final String word;

  _ThingPainter(this.word);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final paint = Paint()..color = _color();
    switch (word) {
      case 'sun':
        canvas.drawCircle(c, 28, paint);
        final ray = Paint()
          ..color = const Color(0xFFFFB703)
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          canvas.drawLine(
            c + Offset(math.cos(a), math.sin(a)) * 36,
            c + Offset(math.cos(a), math.sin(a)) * 52,
            ray,
          );
        }
      case 'ball':
        canvas.drawCircle(c, 34, paint);
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: 34),
          -0.4,
          2.2,
          false,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5,
        );
      case 'hat':
        canvas.drawOval(
          Rect.fromCenter(center: c.translate(0, 16), width: 90, height: 22),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c.translate(0, -6), width: 48, height: 36),
            const Radius.circular(8),
          ),
          paint,
        );
      case 'bus':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c, width: 100, height: 52),
            const Radius.circular(10),
          ),
          paint,
        );
        canvas.drawCircle(c.translate(-28, 28), 8, Paint()..color = const Color(0xFF1A3A5C));
        canvas.drawCircle(c.translate(28, 28), 8, Paint()..color = const Color(0xFF1A3A5C));
      case 'cup':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c, width: 48, height: 46),
            const Radius.circular(6),
          ),
          paint,
        );
        canvas.drawArc(
          Rect.fromCenter(center: c.translate(30, 0), width: 24, height: 28),
          -1.2,
          2.4,
          false,
          Paint()
            ..color = paint.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6,
        );
      case 'car':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c.translate(0, 8), width: 100, height: 32),
            const Radius.circular(8),
          ),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c.translate(6, -12), width: 52, height: 26),
            const Radius.circular(8),
          ),
          paint,
        );
        canvas.drawCircle(c.translate(-28, 24), 9, Paint()..color = const Color(0xFF1A3A5C));
        canvas.drawCircle(c.translate(28, 24), 9, Paint()..color = const Color(0xFF1A3A5C));
      default:
        canvas.drawCircle(c, 34, paint);
        canvas.drawCircle(c.translate(-12, -8), 4, Paint()..color = const Color(0xFF1A3A5C));
        canvas.drawCircle(c.translate(12, -8), 4, Paint()..color = const Color(0xFF1A3A5C));
        canvas.drawArc(
          Rect.fromCenter(center: c.translate(0, 8), width: 22, height: 16),
          0.2,
          2.7,
          false,
          Paint()
            ..color = const Color(0xFF1A3A5C)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
        if (word == 'cat' || word == 'dog') {
          final ear = Path()
            ..moveTo(c.dx - 24, c.dy - 18)
            ..lineTo(c.dx - 10, c.dy - 36)
            ..lineTo(c.dx - 4, c.dy - 16)
            ..close();
          canvas.drawPath(ear, paint);
          canvas.drawPath(ear.shift(const Offset(28, 0)), paint);
        }
        if (word == 'pig') {
          canvas.drawOval(
            Rect.fromCenter(center: c.translate(0, 6), width: 18, height: 12),
            Paint()..color = const Color(0xFFFF5A8A),
          );
        }
        if (word == 'bee') {
          canvas.drawRect(
            Rect.fromCenter(center: c, width: 8, height: 50),
            Paint()..color = const Color(0xFF1A3A5C),
          );
        }
    }
  }

  Color _color() {
    switch (word) {
      case 'cat':
        return const Color(0xFFFF9F1C);
      case 'dog':
        return const Color(0xFFC47A3A);
      case 'sun':
        return const Color(0xFFFFD23F);
      case 'ball':
        return const Color(0xFFFF5A7A);
      case 'hat':
        return const Color(0xFFB983FF);
      case 'bus':
        return const Color(0xFFFFD23F);
      case 'cup':
        return const Color(0xFF4D96FF);
      case 'pig':
        return const Color(0xFFFF7AD9);
      case 'bee':
        return const Color(0xFFFFD23F);
      default:
        return const Color(0xFF4D96FF);
    }
  }

  @override
  bool shouldRepaint(covariant _ThingPainter oldDelegate) => oldDelegate.word != word;
}

class _LetterSkyPainter extends CustomPainter {
  final List<_LetterBalloon> balloons;

  _LetterSkyPainter({required this.balloons});

  @override
  void paint(Canvas canvas, Size size) {
    for (final balloon in balloons) {
      final c = Offset(balloon.x * size.width, balloon.y * size.height);
      canvas.drawCircle(c, balloon.size * 0.72, Paint()..color = balloon.color);
      canvas.drawCircle(
        c.translate(-balloon.size * 0.18, -balloon.size * 0.18),
        balloon.size * 0.16,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: balloon.letter,
          style: TextStyle(
            fontSize: balloon.size * 0.7,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _LetterSkyPainter oldDelegate) => true;
}

Uint8List _tone(double freq, double seconds, double volume) {
  const rate = 22050;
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
    final env = ((count - i) / count).clamp(0.0, 1.0);
    final sample = math.sin(2 * math.pi * freq * t);
    add16((sample * env * volume * 32767).round().clamp(-32767, 32767));
  }
  return bytes.toBytes();
}
