import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import '../services/tts_service.dart';

class SpellingGameScreen extends StatefulWidget {
  const SpellingGameScreen({super.key});

  @override
  State<SpellingGameScreen> createState() => _SpellingGameScreenState();
}

class _SpellWord {
  final String text;
  final String asset;

  const _SpellWord(this.text, this.asset);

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
    _SpellWord('cat', 'assets/spelling/cat.jpg'),
    _SpellWord('dog', 'assets/spelling/dog.jpg'),
    _SpellWord('sun', 'assets/spelling/sun.jpg'),
    _SpellWord('ball', 'assets/spelling/ball.jpg'),
    _SpellWord('hat', 'assets/spelling/hat.jpg'),
    _SpellWord('bus', 'assets/spelling/bus.jpg'),
    _SpellWord('cup', 'assets/spelling/cup.jpg'),
    _SpellWord('pig', 'assets/spelling/pig.jpg'),
    _SpellWord('bee', 'assets/spelling/bee.jpg'),
    _SpellWord('car', 'assets/spelling/car.jpg'),
  ];

  static const _cheers = ['Well Done!!', 'Nice Work!!', 'Great Job!!'];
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
  int _cheerPick = 0;
  String _cheerText = 'Well Done!!';
  bool _celebrating = false;
  bool _finishing = false;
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
    _say(_word.text);
  }

  Future<void> _say(String text) async {
    if (!mounted || text.trim().isEmpty) return;
    try {
      await context.read<TtsService>().speak(text);
    } catch (_) {}
  }

  Future<void> _finishWord(String lastLetter) async {
    final ticket = _advanceTicket;
    final word = _word.text;
    await _say(lastLetter);
    if (!mounted || ticket != _advanceTicket) return;
    await _say(word);
    if (!mounted || ticket != _advanceTicket) return;
    setState(() {
      _celebrating = true;
      _cheerText = _cheers[_cheerPick % _cheers.length];
      _cheerPick += 1;
      _stars += 1;
    });
    _say(_cheerText);
  }

  void _startWord() {
    _advanceTicket++;
    _place = 0;
    _celebrating = false;
    _finishing = false;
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
    _startWord();
    setState(() {});
    _say(_word.text);
  }

  void _correct() {
    _play(_yesSound);
    _place += 1;
    if (_place >= _word.letters.length) {
      _finishing = true;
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
    if (_celebrating || _finishing || _mode != 'balloons') return;
    final balloon = _balloons[index];
    final needed = _word.letters[_place];
    final correct = balloon.letter == needed;
    final finished = correct && _place + 1 >= _word.letters.length;
    if (correct) {
      _built[_place] = needed;
      _correct();
    } else {
      _wrong();
    }
    if (finished) {
      _balloons.removeAt(index);
      _finishWord(balloon.letter);
    } else {
      _balloons[index] = _spawn();
      _say(balloon.letter);
    }
    setState(() {});
  }

  void _tapPoolLetter(int index) {
    if (_celebrating || _finishing || _mode != 'builder' || index >= _pool.length) return;
    final letter = _pool[index];
    final correct = letter == _word.letters[_place];
    final finished = correct && _place + 1 >= _word.letters.length;
    if (correct) {
      _built[_place] = letter;
      _pool.removeAt(index);
      _correct();
    } else {
      _wrong();
    }
    if (finished) {
      _finishWord(letter);
    } else {
      _say(letter);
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
    if (_celebrating) return _celebration();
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
                height: 170,
                child: _wordArt(),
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
          onPressed: () {
            _advanceTicket++;
            if (mounted) context.read<TtsService>().stop();
            setState(() => _mode = 'menu');
          },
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
          SizedBox(height: 88, child: _wordArt()),
          const SizedBox(height: 4),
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

  Widget _wordArt() {
    return Image.asset(
      _word.asset,
      fit: BoxFit.contain,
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

  Widget _celebration() {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.star, color: Color(0xFFFFB703), size: 78),
                  Icon(Icons.star, color: Color(0xFFFFB703), size: 92),
                  Icon(Icons.star, color: Color(0xFFFFB703), size: 78),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(child: _wordArt()),
              const SizedBox(height: 8),
              Text(
                _cheerText,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1A3A5C),
                ),
              ),
              const SizedBox(height: 18),
              _BoardButton(label: 'Next', onTap: _nextWord),
            ],
          ),
        ),
      ),
    );
  }
}

class _BoardButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _BoardButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 88,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFF2BD15A),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFF128A32), width: 4),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFF128A32),
              blurRadius: 0,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 6
                  ..color = Colors.black,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ],
        ),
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
