import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/tts_service.dart';

class ShapeMatchScreen extends StatefulWidget {
  const ShapeMatchScreen({super.key});

  @override
  State<ShapeMatchScreen> createState() => _ShapeMatchScreenState();
}

enum _Kind { circle, square, triangle, star, heart, diamond }

class _Shape {
  final String name;
  final _Kind kind;

  const _Shape(this.name, this.kind);
}

class _ShapeMatchScreenState extends State<ShapeMatchScreen> with SingleTickerProviderStateMixin {
  static const _shapes = <_Shape>[
    _Shape('circle', _Kind.circle),
    _Shape('square', _Kind.square),
    _Shape('triangle', _Kind.triangle),
    _Shape('star', _Kind.star),
    _Shape('heart', _Kind.heart),
    _Shape('diamond', _Kind.diamond),
  ];

  static const _colors = <Color>[
    Color(0xFFE23B3B),
    Color(0xFF2F6BFF),
    Color(0xFFFFC107),
    Color(0xFF22B14C),
    Color(0xFFFF7A1A),
    Color(0xFF7B3FF2),
  ];

  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();
  late final AudioPlayer _player = AudioPlayer();
  late final Uint8List _popWav = _popSound();
  late final Uint8List _soft = _tone(196, 0.18, 0.2);
  final math.Random _random = math.Random();

  _Shape? _target;
  List<_Shape> _choices = const [];
  List<Color> _choiceColors = const [];
  int _score = 0;
  int _matched = 0;
  int _wrongStreak = 0;
  int _roundTicket = 0;
  int _shakeTicket = 0;
  bool _busy = false;
  int? _popped;
  int? _shake;

  _Shape get _goal => _target!;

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
      var next = _shapes[_random.nextInt(_shapes.length)];
      var guard = 0;
      while (next.name == previous && guard < 8) {
        next = _shapes[_random.nextInt(_shapes.length)];
        guard++;
      }
      _target = next;
    }
    final others = _shapes.where((shape) => shape.name != _goal.name).toList()..shuffle(_random);
    _choices = <_Shape>[_goal, others[0], others[1], others[2]]..shuffle(_random);
    final colors = List<Color>.from(_colors)..shuffle(_random);
    _choiceColors = colors.take(4).toList();
    _popped = null;
    _shake = null;
    _wrongStreak = 0;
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
      _wrongStreak = 0;
      final change = _matched >= 3;
      final ticket = ++_roundTicket;
      setState(() {});
      _play(_popWav);
      if (mounted) context.read<TtsService>().speak('Yay!');
      Future.delayed(const Duration(milliseconds: 850), () {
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
        title: const Text('Shapes'),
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
                'Find this shape',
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
                child: CustomPaint(
                  size: const Size(128, 128),
                  painter: _ShapePainter(_goal.kind, Colors.black),
                ),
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
                child: Stack(
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        const gap = 24.0;
                        final columns = constraints.maxWidth > 700 && constraints.maxWidth > constraints.maxHeight ? 4 : 2;
                        final rows = columns == 4 ? 1 : 2;
                        final fit = math.min(
                          (constraints.maxWidth - gap * (columns - 1)) / columns,
                          (constraints.maxHeight - gap * (rows - 1)) / rows,
                        );
                        final side = fit.clamp(84.0, 150.0).toDouble();
                        return Center(
                          child: SizedBox(
                            width: side * columns + gap * (columns - 1),
                            height: side * rows + gap * (rows - 1),
                            child: Wrap(
                              spacing: gap,
                              runSpacing: gap,
                              children: [
                                for (var index = 0; index < _choices.length; index++)
                                  SizedBox(
                                    width: side,
                                    height: side,
                                    child: _Choice(
                                      bob: _bob,
                                      index: index,
                                      size: side,
                                      bigger: _wrongStreak >= 3 && _choices[index].name == _goal.name,
                                      kind: _choices[index].kind,
                                      color: _choiceColors[index],
                                      popped: _popped == index,
                                      shaking: _shake == index,
                                      onTap: () => _tap(index),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    if (_popped != null)
                      const IgnorePointer(
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('🤗', style: TextStyle(fontSize: 92, height: 1)),
                              Text(
                                'Yay!',
                                style: TextStyle(
                                  fontSize: 72,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF1A3A5C),
                                  height: 1,
                                ),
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
  final double size;
  final bool bigger;
  final _Kind kind;
  final Color color;
  final bool popped;
  final bool shaking;
  final VoidCallback onTap;

  const _Choice({
    required this.bob,
    required this.index,
    required this.size,
    required this.bigger,
    required this.kind,
    required this.color,
    required this.popped,
    required this.shaking,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final shape = size * 0.78;
    return AnimatedBuilder(
      animation: bob,
      builder: (context, child) {
        final float = math.sin((bob.value + index * 0.17) * math.pi * 2) * 6;
        final shake = shaking ? math.sin(bob.value * math.pi * 10) * 10 : 0.0;
        return Transform.translate(offset: Offset(shake, float), child: child);
      },
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Center(
          child: SizedBox(
            width: shape,
            height: shape,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                if (popped)
                  ...List.generate(8, (bit) {
                    final angle = bit / 8 * math.pi * 2;
                    return Transform.translate(
                      offset: Offset(math.cos(angle) * shape * 0.42, math.sin(angle) * shape * 0.42),
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                      ),
                    );
                  }),
                AnimatedScale(
                  scale: popped ? 1.45 : (bigger ? 1.25 : 1),
                  duration: const Duration(milliseconds: 280),
                  child: AnimatedOpacity(
                    opacity: popped ? 0 : 1,
                    duration: const Duration(milliseconds: 220),
                    child: CustomPaint(
                      size: Size(shape, shape),
                      painter: _ShapePainter(kind, color),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShapePainter extends CustomPainter {
  final _Kind kind;
  final Color color;
  final bool outlineOnly;

  const _ShapePainter(this.kind, this.color, {this.outlineOnly = false});

  @override
  void paint(Canvas canvas, Size size) {
    final inset = size.shortestSide * 0.08;
    final box = Rect.fromLTWH(inset, inset, size.width - inset * 2, size.height - inset * 2);
    final path = _path(box);
    canvas.drawPath(path, Paint()..color = outlineOnly ? const Color(0xFFFFF8E7) : color);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(4, size.shortestSide * 0.045)
        ..strokeJoin = kind == _Kind.circle ? StrokeJoin.round : StrokeJoin.miter
        ..strokeMiterLimit = 8
        ..strokeCap = StrokeCap.butt,
    );
  }

  Path _path(Rect box) {
    switch (kind) {
      case _Kind.circle:
        return Path()..addOval(box);
      case _Kind.square:
        return Path()..addRect(box);
      case _Kind.triangle:
        return Path()
          ..moveTo(box.center.dx, box.top)
          ..lineTo(box.right, box.bottom)
          ..lineTo(box.left, box.bottom)
          ..close();
      case _Kind.star:
        return _star(box);
      case _Kind.heart:
        return _heart(box);
      case _Kind.diamond:
        return Path()
          ..moveTo(box.center.dx, box.top)
          ..lineTo(box.right, box.center.dy)
          ..lineTo(box.center.dx, box.bottom)
          ..lineTo(box.left, box.center.dy)
          ..close();
    }
  }

  Path _star(Rect box) {
    final path = Path();
    final center = box.center;
    final outer = box.width / 2;
    final inner = outer * 0.46;
    for (var i = 0; i < 10; i++) {
      final angle = -math.pi / 2 + i * math.pi / 5;
      final radius = i.isEven ? outer : inner;
      final point = center + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    return path;
  }

  Path _heart(Rect box) {
    final w = box.width;
    final h = box.height;
    final l = box.left;
    final t = box.top;
    return Path()
      ..moveTo(l + w * 0.5, t + h * 0.88)
      ..cubicTo(l + w * 0.18, t + h * 0.62, l + w * 0.05, t + h * 0.38, l + w * 0.24, t + h * 0.24)
      ..cubicTo(l + w * 0.36, t + h * 0.14, l + w * 0.48, t + h * 0.26, l + w * 0.5, t + h * 0.36)
      ..cubicTo(l + w * 0.52, t + h * 0.26, l + w * 0.64, t + h * 0.14, l + w * 0.76, t + h * 0.24)
      ..cubicTo(l + w * 0.95, t + h * 0.38, l + w * 0.82, t + h * 0.62, l + w * 0.5, t + h * 0.88)
      ..close();
  }

  @override
  bool shouldRepaint(covariant _ShapePainter oldDelegate) {
    return oldDelegate.kind != kind || oldDelegate.color != color || oldDelegate.outlineOnly != outlineOnly;
  }
}

Uint8List _popSound() {
  const rate = 22050;
  const seconds = 0.09;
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
    final t = i / count;
    final env = math.pow(1 - t, 3).toDouble();
    final freq = 980 - 760 * t;
    final sample = math.sin(2 * math.pi * freq * (i / rate));
    add16((sample * env * 0.7 * 32767).round().clamp(-32767, 32767));
  }
  return bytes.toBytes();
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
