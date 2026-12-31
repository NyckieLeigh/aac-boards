import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/tts_service.dart';

class ColorMatchScreen extends StatefulWidget {
  const ColorMatchScreen({super.key});

  @override
  State<ColorMatchScreen> createState() => _ColorMatchScreenState();
}

class _Swatch {
  final String name;
  final Color color;

  const _Swatch(this.name, this.color);
}

class _ColorMatchScreenState extends State<ColorMatchScreen> with SingleTickerProviderStateMixin {
  static const _palette = <_Swatch>[
    _Swatch('red', Color(0xFFE23B3B)),
    _Swatch('blue', Color(0xFF2F6BFF)),
    _Swatch('yellow', Color(0xFFFFC107)),
    _Swatch('green', Color(0xFF22B14C)),
    _Swatch('orange', Color(0xFFFF7A1A)),
    _Swatch('purple', Color(0xFF7B3FF2)),
  ];

  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();
  late final AudioPlayer _player = AudioPlayer();
  late final Uint8List _happy = _tone(784, 0.16, 0.42);
  late final Uint8List _soft = _tone(196, 0.18, 0.2);
  final math.Random _random = math.Random();

  _Swatch? _target;
  List<_Swatch> _choices = const [];
  int _score = 0;
  int _matched = 0;
  int _roundTicket = 0;
  int _shakeTicket = 0;
  bool _busy = false;
  int? _popped;
  int? _shake;

  _Swatch get _goal => _target!;

  @override
  void initState() {
    super.initState();
    _deal(freshTarget: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _say());
  }

  @override
  void dispose() {
    _bob.dispose();
    _player.dispose();
    super.dispose();
  }

  void _say() {
    if (!mounted || _target == null) return;
    context.read<TtsService>().speak(_goal.name);
  }

  void _deal({required bool freshTarget}) {
    if (freshTarget || _target == null) {
      final previous = _target?.name ?? '';
      var next = _palette[_random.nextInt(_palette.length)];
      var guard = 0;
      while (next.name == previous && guard < 8) {
        next = _palette[_random.nextInt(_palette.length)];
        guard++;
      }
      _target = next;
    }
    final others = _palette.where((swatch) => swatch.name != _goal.name).toList()..shuffle(_random);
    _choices = <_Swatch>[_goal, others[0], others[1], others[2]]..shuffle(_random);
    _popped = null;
    _shake = null;
  }

  Future<void> _play(Uint8List wav) async {
    try {
      await _player.stop();
      await _player.play(BytesSource(wav, mimeType: 'audio/wav'));
    } catch (_) {}
  }

  void _tap(int index) {
    if (_busy || index < 0 || index >= _choices.length) return;
    if (_choices[index].name == _goal.name) {
      _busy = true;
      _score++;
      _matched++;
      _popped = index;
      final change = _matched >= 3;
      final ticket = ++_roundTicket;
      setState(() {});
      _play(_happy);
      Future.delayed(const Duration(milliseconds: 560), () {
        if (!mounted || ticket != _roundTicket) return;
        if (change) _matched = 0;
        _deal(freshTarget: change);
        _busy = false;
        setState(() {});
        if (change) _say();
      });
      return;
    }
    _shake = index;
    final ticket = ++_shakeTicket;
    setState(() {});
    _play(_soft);
    Future.delayed(const Duration(milliseconds: 420), () {
      if (!mounted || ticket != _shakeTicket) return;
      _shake = null;
      setState(() {});
    });
  }

  void _restart() {
    _roundTicket++;
    _shakeTicket++;
    _score = 0;
    _matched = 0;
    _busy = false;
    _deal(freshTarget: true);
    setState(() {});
    _say();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(
        title: const Text('Colors'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            children: [
              Row(
                children: [
                  const Text(
                    'Score',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF3E5670),
                    ),
                  ),
                  const SizedBox(width: 10),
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
                  _Pips(filled: _matched),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Find this color',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF8A7355),
                ),
              ),
              const SizedBox(height: 8),
              AnimatedBuilder(
                animation: _bob,
                builder: (context, child) {
                  final bob = math.sin(_bob.value * math.pi * 2) * 6;
                  return Transform.translate(offset: Offset(0, bob), child: child);
                },
                child: _Balloon(color: _goal.color, size: 132),
              ),
              const SizedBox(height: 4),
              Text(
                _goal.name,
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1A3A5C),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth > 700;
                    return GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: wide ? 4 : 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: _choices.length,
                      itemBuilder: (context, index) {
                        return _Choice(
                          bob: _bob,
                          index: index,
                          color: _choices[index].color,
                          popped: _popped == index,
                          shaking: _shake == index,
                          onTap: () => _tap(index),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _restart,
                child: Container(
                  width: double.infinity,
                  height: 76,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E7),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFC4A46A), width: 3),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFFC4A46A),
                        blurRadius: 0,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Text(
                    'Restart',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1A3A5C),
                    ),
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

class _Choice extends StatelessWidget {
  final Animation<double> bob;
  final int index;
  final Color color;
  final bool popped;
  final bool shaking;
  final VoidCallback onTap;

  const _Choice({
    required this.bob,
    required this.index,
    required this.color,
    required this.popped,
    required this.shaking,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: bob,
      builder: (context, child) {
        final float = math.sin((bob.value + index * 0.17) * math.pi * 2) * 7;
        final shake = shaking ? math.sin(bob.value * math.pi * 10) * 12 : 0.0;
        return Transform.translate(offset: Offset(shake, float), child: child);
      },
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: popped ? 1.18 : 1,
          duration: const Duration(milliseconds: 180),
          child: FittedBox(
            fit: BoxFit.contain,
            child: _Balloon(color: color, size: 118),
          ),
        ),
      ),
    );
  }
}

class _Balloon extends StatelessWidget {
  final Color color;
  final double size;

  const _Balloon({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(color: Colors.black, width: 4),
          ),
          child: Align(
            alignment: const Alignment(-0.35, -0.35),
            child: Container(
              width: size * 0.22,
              height: size * 0.12,
              decoration: BoxDecoration(
                color: const Color(0xCCFFFFFF),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ),
        Container(
          width: size * 0.1,
          height: size * 0.08,
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: Colors.black, width: 3),
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(8),
              bottomRight: Radius.circular(8),
            ),
          ),
        ),
        Container(
          width: 3,
          height: size * 0.16,
          color: const Color(0xFF1A3A5C),
        ),
      ],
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
