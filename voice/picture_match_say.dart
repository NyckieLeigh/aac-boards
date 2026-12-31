import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/tts_service.dart';

class PictureMatchScreen extends StatefulWidget {
  const PictureMatchScreen({super.key});

  @override
  State<PictureMatchScreen> createState() => _PictureMatchScreenState();
}

class _Pic {
  final String word;
  final String asset;

  const _Pic(this.word, this.asset);
}

class _PictureMatchScreenState extends State<PictureMatchScreen> with SingleTickerProviderStateMixin {
  static const _pics = <_Pic>[
    _Pic('cat', 'assets/spelling/cat.jpg'),
    _Pic('dog', 'assets/spelling/dog.jpg'),
    _Pic('sun', 'assets/spelling/sun.jpg'),
    _Pic('ball', 'assets/spelling/ball.jpg'),
    _Pic('hat', 'assets/spelling/hat.jpg'),
    _Pic('bus', 'assets/spelling/bus.jpg'),
    _Pic('cup', 'assets/spelling/cup.jpg'),
    _Pic('pig', 'assets/spelling/pig.jpg'),
    _Pic('bee', 'assets/spelling/bee.jpg'),
    _Pic('car', 'assets/spelling/car.jpg'),
  ];

  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();
  late final AudioPlayer _player = AudioPlayer();
  late final Uint8List _happy = _tone(784, 0.16, 0.42);
  late final Uint8List _soft = _tone(196, 0.18, 0.2);
  final math.Random _random = math.Random();

  List<_Pic> _deck = [];
  int _cursor = 0;
  List<String> _choices = const [];
  int _score = 0;
  int _wrongStreak = 0;
  int _roundTicket = 0;
  int _shakeTicket = 0;
  bool _busy = false;
  int? _shake;
  int? _picked;
  int _shown = 0;

  _Pic get _goal => _deck[_cursor];

  @override
  void initState() {
    super.initState();
    _deal(fresh: true);
  }

  @override
  void dispose() {
    _bob.dispose();
    _player.dispose();
    super.dispose();
  }

  void _deal({required bool fresh}) {
    if (fresh || _deck.isEmpty) {
      _deck = List<_Pic>.of(_pics)..shuffle(_random);
      _cursor = 0;
    } else {
      _cursor++;
      if (_cursor >= _deck.length) {
        _deck.shuffle(_random);
        _cursor = 0;
      }
    }
    final others = _pics.where((pic) => pic.word != _goal.word).toList()..shuffle(_random);
    _choices = <String>[_goal.word, others[0].word, others[1].word]..shuffle(_random);
    _shake = null;
    _picked = null;
    _wrongStreak = 0;
    _shown++;
  }

  Future<void> _play(Uint8List wav) async {
    try {
      await _player.stop();
      await _player.play(BytesSource(wav, mimeType: 'audio/wav'));
    } catch (_) {}
  }

  void _tap(int index) {
    if (_busy || index < 0 || index >= _choices.length) return;
    final word = _choices[index];
    final tts = context.read<TtsService>();
    if (word == _goal.word) {
      _busy = true;
      _score++;
      _picked = index;
      _wrongStreak = 0;
      final ticket = ++_roundTicket;
      setState(() {});
      _play(_happy);
      tts.speak(word).then((_) {
        if (!mounted) return;
        tts.speak('Yay!');
      });
      Future.delayed(const Duration(milliseconds: 2200), () {
        if (!mounted || ticket != _roundTicket) return;
        _deal(fresh: false);
        _busy = false;
        setState(() {});
      });
      return;
    }
    tts.speak(word);
    _shake = index;
    _wrongStreak++;
    final ticket = ++_shakeTicket;
    setState(() {});
    _play(_soft);
    Future.delayed(const Duration(milliseconds: 420), () {
      if (!mounted || ticket != _shakeTicket) return;
      _shake = null;
      setState(() {});
    });
  }

  void _sayPicture() {
    if (!mounted || _deck.isEmpty) return;
    context.read<TtsService>().speak(_goal.word);
  }

  void _restart() {
    _roundTicket++;
    _shakeTicket++;
    _score = 0;
    _busy = false;
    _deal(fresh: true);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(title: const Text('Pictures')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.star, color: Color(0xFFFFC107), size: 40),
                  const SizedBox(width: 8),
                  Text(
                    '$_score',
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      height: 1,
                      color: Color(0xFF1A3A5C),
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'Tap the word',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF8A7355),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Stack(
                  children: [
                    LayoutBuilder(
                  builder: (context, constraints) {
                    final sideBySide = constraints.maxWidth > 700;
                    final picture = _PictureCard(
                      key: ValueKey(_shown),
                      pic: _goal,
                      onTap: _sayPicture,
                    );
                    final words = Column(
                      children: [
                        for (var index = 0; index < _choices.length; index++) ...[
                          if (index > 0) const SizedBox(height: 12),
                          Expanded(
                            child: _WordButton(
                              label: _choices[index],
                              bigger: _wrongStreak >= 3 && _choices[index] == _goal.word,
                              correct: _picked == index,
                              shaking: _shake == index,
                              bob: _bob,
                              onTap: () => _tap(index),
                            ),
                          ),
                        ],
                      ],
                    );
                    if (sideBySide) {
                      return Row(
                        children: [
                          Expanded(child: picture),
                          const SizedBox(width: 16),
                          Expanded(child: words),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        Expanded(flex: 5, child: picture),
                        const SizedBox(height: 12),
                        Expanded(flex: 4, child: words),
                      ],
                    );
                  },
                ),
                    if (_picked != null)
                      IgnorePointer(
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('🤗', style: TextStyle(fontSize: 160, height: 1)),
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  Text(
                                    'Yay!',
                                    style: TextStyle(
                                      fontSize: 120,
                                      fontWeight: FontWeight.w900,
                                      height: 1,
                                      foreground: Paint()
                                        ..style = PaintingStyle.stroke
                                        ..strokeWidth = 12
                                        ..color = const Color(0xFFFF8A00),
                                    ),
                                  ),
                                  const Text(
                                    'Yay!',
                                    style: TextStyle(
                                      fontSize: 120,
                                      fontWeight: FontWeight.w900,
                                      height: 1,
                                      color: Color(0xFFFFF176),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _restart,
                child: Container(
                  width: double.infinity,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E7),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFC4A46A), width: 3),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFFC4A46A), blurRadius: 0, offset: Offset(0, 6)),
                    ],
                  ),
                  child: const Text(
                    'Restart',
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFF1A3A5C)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PictureCard extends StatefulWidget {
  final _Pic pic;
  final VoidCallback onTap;

  const _PictureCard({super.key, required this.pic, required this.onTap});

  @override
  State<_PictureCard> createState() => _PictureCardState();
}

class _PictureCardState extends State<_PictureCard> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      context.read<TtsService>().speak(widget.pic.word);
    });
  }

  @override
  Widget build(BuildContext context) {
    final pic = widget.pic;
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        child: Container(
          key: ValueKey(pic.word),
          width: double.infinity,
          height: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.black, width: 4),
          ),
          child: Image.asset(
            pic.asset,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(Icons.image, size: 96, color: Color(0xFF8A7355)),
          ),
        ),
      ),
    );
  }
}

class _WordButton extends StatelessWidget {
  final String label;
  final bool bigger;
  final bool correct;
  final bool shaking;
  final Animation<double> bob;
  final VoidCallback onTap;

  const _WordButton({
    required this.label,
    required this.bigger,
    required this.correct,
    required this.shaking,
    required this.bob,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final shown = label[0].toUpperCase() + label.substring(1);
    final font = bigger ? 50.0 : 40.0;
    return AnimatedBuilder(
      animation: bob,
      builder: (context, child) {
        final shake = shaking ? math.sin(bob.value * math.pi * 10) * 10 : 0.0;
        return Transform.translate(offset: Offset(shake, 0), child: child);
      },
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedScale(
          scale: correct ? 1.06 : 1,
          duration: const Duration(milliseconds: 220),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFB9E3FF),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFF1A6FA8), width: 4),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFF1A6FA8),
                  blurRadius: 0,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Text(
              shown,
              style: TextStyle(
                fontSize: font,
                fontWeight: FontWeight.w900,
                color: Color(0xFF123A6B),
              ),
            ),
          ),
        ),
      ),
    );
  }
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
