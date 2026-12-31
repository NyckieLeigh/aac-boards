import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import '../services/tts_service.dart';

class NumberPopScreen extends StatefulWidget {
  const NumberPopScreen({super.key});

  @override
  State<NumberPopScreen> createState() => _NumberPopScreenState();
}

class _Bubble {
  int number;
  double x;
  double y;
  double speed;
  double size;
  Color color;
  double wobble;

  _Bubble({
    required this.number,
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
    required this.color,
    required this.wobble,
  });
}

class _Bit {
  double x;
  double y;
  double vx;
  double vy;
  Color color;
  double life;

  _Bit({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.color,
    required this.life,
  });
}

class _NumberPopScreenState extends State<NumberPopScreen> with SingleTickerProviderStateMixin {
  static const _names = ['zero', 'one', 'two', 'three', 'four', 'five'];
  static const _colors = <Color>[
    Color(0xFFE23B3B),
    Color(0xFF2F6BFF),
    Color(0xFFFFC107),
    Color(0xFF22B14C),
    Color(0xFFFF7A1A),
    Color(0xFF7B3FF2),
  ];
  static const _notes = <double>[262, 294, 330, 392, 440, 523];

  final math.Random _random = math.Random();
  final List<_Bubble> _bubbles = [];
  final List<_Bit> _bits = [];
  late final Ticker _ticker = createTicker(_tick)..start();
  late final AudioPlayer _player = AudioPlayer();
  Duration _last = Duration.zero;
  double _time = 0;
  int _target = 1;
  int _score = 0;
  int _matched = 0;
  int _note = 0;
  bool _said = false;

  @override
  void initState() {
    super.initState();
    _target = 1 + _random.nextInt(5);
    for (var i = 0; i < 5; i++) {
      _bubbles.add(_make(start: 0.15 + i * 0.18));
    }
    if (!_bubbles.any((bubble) => bubble.number == _target)) {
      _bubbles.first.number = _target;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _say());
  }

  @override
  void dispose() {
    _ticker.dispose();
    _player.dispose();
    super.dispose();
  }

  _Bubble _make({required double start}) {
    return _Bubble(
      number: 1 + _random.nextInt(5),
      x: 0.12 + _random.nextDouble() * 0.76,
      y: start,
      speed: 0.045 + _random.nextDouble() * 0.035,
      size: 96 + _random.nextDouble() * 28,
      color: _colors[_random.nextInt(_colors.length)],
      wobble: _random.nextDouble() * math.pi * 2,
    );
  }

  void _say() {
    if (!mounted || _said && _matched != 0) return;
    _said = true;
    context.read<TtsService>().speak(_names[_target]);
  }

  void _speakTarget() {
    if (!mounted) return;
    context.read<TtsService>().speak(_names[_target]);
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0 || dt > 0.05 || !mounted) return;
    _time += dt;
    for (final bubble in _bubbles) {
      bubble.y -= bubble.speed * dt;
      bubble.x += math.sin(_time * 1.4 + bubble.wobble) * 0.012 * dt;
      bubble.x = bubble.x.clamp(0.08, 0.92);
    }
    _bubbles.removeWhere((bubble) => bubble.y < -0.2);
    while (_bubbles.length < 5) {
      final bubble = _make(start: 1.05 + _random.nextDouble() * 0.2);
      if (!_bubbles.any((item) => item.number == _target)) {
        bubble.number = _target;
      }
      _bubbles.add(bubble);
    }
    for (final bit in _bits) {
      bit.x += bit.vx * dt;
      bit.y += bit.vy * dt;
      bit.vy += 40 * dt;
      bit.life -= dt / 0.45;
    }
    _bits.removeWhere((bit) => bit.life <= 0);
    setState(() {});
  }

  Future<void> _play(Uint8List wav) async {
    try {
      await _player.stop();
      await _player.play(BytesSource(wav, mimeType: 'audio/wav'));
    } catch (_) {}
  }

  void _pop(Offset point, Size area) {
    for (var i = _bubbles.length - 1; i >= 0; i--) {
      final bubble = _bubbles[i];
      final center = Offset(bubble.x * area.width, bubble.y * area.height);
      if ((point - center).distance > bubble.size / 2) continue;
      _bubbles.removeAt(i);
      _burst(center, bubble.color);
      if (bubble.number == _target) {
        _score++;
        _matched++;
        _play(_tone(_notes[_note % _notes.length], 0.16, 0.4));
        _note++;
        if (_matched >= 3) {
          var next = 1 + _random.nextInt(5);
          var guard = 0;
          while (next == _target && guard < 6) {
            next = 1 + _random.nextInt(5);
            guard++;
          }
          _target = next;
          _matched = 0;
          if (_bubbles.isNotEmpty && !_bubbles.any((item) => item.number == _target)) {
            _bubbles.first.number = _target;
          }
          _speakTarget();
        }
      } else {
        _play(_tone(180, 0.16, 0.18));
      }
      setState(() {});
      return;
    }
  }

  void _burst(Offset at, Color color) {
    for (var i = 0; i < 10; i++) {
      final angle = i / 10 * math.pi * 2;
      final speed = 90 + _random.nextDouble() * 70;
      _bits.add(_Bit(
        x: at.dx,
        y: at.dy,
        vx: math.cos(angle) * speed,
        vy: math.sin(angle) * speed,
        color: i.isEven ? color : Colors.white,
        life: 1,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFB9E6FF),
      appBar: AppBar(title: const Text('Numbers')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  const Text(
                    'Score',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF1A3A5C)),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '$_score',
                    style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, height: 1, color: Color(0xFF1A3A5C)),
                  ),
                  const Spacer(),
                  _Pips(filled: _matched),
                ],
              ),
            ),
            const Text(
              'Pop this number',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF3E5670)),
            ),
            const SizedBox(height: 6),
            Container(
              width: 110,
              height: 110,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF176),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.black, width: 4),
              ),
              child: Text(
                '$_target',
                style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w900, color: Color(0xFF1A3A5C), height: 1),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final area = Size(constraints.maxWidth, constraints.maxHeight);
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (details) => _pop(details.localPosition, area),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        for (final bubble in _bubbles)
                          Positioned(
                            left: bubble.x * area.width - bubble.size / 2,
                            top: bubble.y * area.height - bubble.size / 2,
                            child: _BubbleFace(number: bubble.number, size: bubble.size, color: bubble.color),
                          ),
                        for (final bit in _bits)
                          Positioned(
                            left: bit.x - 7,
                            top: bit.y - 7,
                            child: Opacity(
                              opacity: bit.life.clamp(0, 1),
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(color: bit.color, shape: BoxShape.circle),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pips extends StatelessWidget {
  final int filled;

  const _Pips({required this.filled});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(3, (index) {
        final on = index < filled;
        return Container(
          width: 18,
          height: 18,
          margin: const EdgeInsets.only(left: 6),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? const Color(0xFF22B14C) : const Color(0xFFE7D7B4),
            border: Border.all(color: const Color(0xFF1A3A5C), width: 2),
          ),
        );
      }),
    );
  }
}

class _BubbleFace extends StatelessWidget {
  final int number;
  final double size;
  final Color color;

  const _BubbleFace({required this.number, required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    final label = '$number';
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              border: Border.all(color: Colors.black, width: 4),
            ),
          ),
          Positioned(
            top: size * 0.16,
            left: size * 0.22,
            child: Container(
              width: size * 0.22,
              height: size * 0.12,
              decoration: BoxDecoration(
                color: const Color(0xCCFFFFFF),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: size * 0.42,
              fontWeight: FontWeight.w900,
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 6
                ..color = Colors.black,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: size * 0.42,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ],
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
