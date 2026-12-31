import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/tts_service.dart';

class LetterTraceScreen extends StatefulWidget {
  const LetterTraceScreen({super.key});

  @override
  State<LetterTraceScreen> createState() => _LetterTraceScreenState();
}

class _Glyph {
  final String letter;
  final String spoken;
  final List<List<Offset>> strokes;

  const _Glyph(this.letter, this.spoken, this.strokes);
}

class _LetterTraceScreenState extends State<LetterTraceScreen> {
  static const _colors = <Color>[
    Color(0xFF2BD15A),
    Color(0xFF2F80FF),
    Color(0xFFFF4D6D),
    Color(0xFFFF9F1C),
    Color(0xFFB15CFF),
  ];

  late final List<_Glyph> _letters = _buildLetters();
  late final AudioPlayer _player = AudioPlayer();
  late final Uint8List _happy = _tone(659.25, 0.22, 0.45);

  int _index = 0;
  int _ticket = 0;
  bool _burst = false;
  List<int> _covered = [];
  List<Offset> _bits = [];

  _Glyph get _letter => _letters[_index];

  int get _totalPoints =>
      _letter.strokes.fold(0, (sum, stroke) => sum + stroke.length);

  int get _donePoints => _covered.fold(0, (sum, count) => sum + count);

  double get _progress {
    final letterPart = _totalPoints == 0 ? 0.0 : _donePoints / _totalPoints;
    return ((_index + letterPart) / _letters.length).clamp(0.0, 1.0);
  }

  @override
  void initState() {
    super.initState();
    _resetStroke();
    WidgetsBinding.instance.addPostFrameCallback((_) => _speak());
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _resetStroke() {
    _covered = List<int>.filled(_letter.strokes.length, 0);
  }

  void _speak() {
    if (!mounted) return;
    context.read<TtsService>().speak(_letter.spoken);
  }

  void _restart() {
    _ticket++;
    _index = 0;
    _burst = false;
    _resetStroke();
    setState(() {});
    _speak();
  }

  void _pointer(Offset local, Size size) {
    if (_burst) return;
    final box = _letterBox(size);
    final point = Offset(
      (local.dx - box.left) / box.width,
      (local.dy - box.top) / box.height,
    );
    if (point.dx < -0.08 || point.dx > 1.08 || point.dy < -0.08 || point.dy > 1.08) {
      return;
    }
    if (_follow(point)) {
      if (_finished) {
        _celebrate();
      } else {
        setState(() {});
      }
    }
  }

  bool get _finished {
    for (var i = 0; i < _letter.strokes.length; i++) {
      if (_covered[i] < _letter.strokes[i].length) return false;
    }
    return true;
  }

  bool _follow(Offset point) {
    const radius = 0.11;
    var changed = false;
    for (var s = 0; s < _letter.strokes.length; s++) {
      final stroke = _letter.strokes[s];
      if (_covered[s] >= stroke.length) continue;
      final start = _covered[s];
      var best = start;
      final end = math.min(stroke.length, start + 16);
      for (var i = start; i < end; i++) {
        if ((stroke[i] - point).distance <= radius) best = i + 1;
      }
      if (best >= stroke.length - 2) best = stroke.length;
      if (best > start) {
        _covered[s] = best;
        changed = true;
      }
      break;
    }
    return changed;
  }

  void _celebrate() {
    if (_burst) return;
    _burst = true;
    _bits = List.generate(16, (i) {
      final angle = i / 16 * math.pi * 2;
      final dist = 0.18 + (i % 4) * 0.08;
      return Offset(0.5 + math.cos(angle) * dist, 0.46 + math.sin(angle) * dist);
    });
    final ticket = ++_ticket;
    setState(() {});
    _player.stop().then((_) {
      _player.play(BytesSource(_happy, mimeType: 'audio/wav'));
    }).catchError((_) {});
    Future.delayed(const Duration(milliseconds: 1100), () {
      if (!mounted || ticket != _ticket) return;
      _index = (_index + 1) % _letters.length;
      _burst = false;
      _resetStroke();
      setState(() {});
      _speak();
    });
  }

  Rect _letterBox(Size size) {
    final side = math.min(size.width, size.height) * 0.92;
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: side,
      height: side,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ink = _colors[_index % _colors.length];
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(
        title: const Text('Tracing'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    _letter.letter,
                    style: const TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.w900,
                      height: 1,
                      color: Color(0xFF1A3A5C),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${_index + 1} of ${_letters.length}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF3E5670),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 18,
                  backgroundColor: const Color(0xFFE7D7B4),
                  color: ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Follow the arrows',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF8A7355),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: const Color(0xFFC4A46A), width: 4),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = Size(constraints.maxWidth, constraints.maxHeight);
                      return Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (event) => _pointer(event.localPosition, size),
                        onPointerMove: (event) => _pointer(event.localPosition, size),
                        child: CustomPaint(
                          size: size,
                          painter: _TracePainter(
                            letter: _letter,
                            covered: _covered,
                            box: _letterBox(size),
                            ink: ink,
                            burst: _burst ? _bits : const [],
                          ),
                        ),
                      );
                    },
                  ),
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

class _TracePainter extends CustomPainter {
  final _Glyph letter;
  final List<int> covered;
  final Rect box;
  final Color ink;
  final List<Offset> burst;

  _TracePainter({
    required this.letter,
    required this.covered,
    required this.box,
    required this.ink,
    required this.burst,
  });

  Offset _at(Offset point) => box.topLeft + Offset(point.dx * box.width, point.dy * box.height);

  @override
  void paint(Canvas canvas, Size size) {
    final dot = Paint()..color = const Color(0xFF8FB4D8);
    final guide = Path();
    var started = false;
    Offset? startHere;
    for (var s = 0; s < letter.strokes.length; s++) {
      final stroke = letter.strokes[s];
      final done = s < covered.length ? covered[s] : 0;
      Offset? lastDot;
      if (done > 1) {
        guide.moveTo(_at(stroke[0]).dx, _at(stroke[0]).dy);
        for (var i = 1; i < done; i++) {
          final p = _at(stroke[i]);
          guide.lineTo(p.dx, p.dy);
        }
      }
      for (var i = done; i < stroke.length; i++) {
        final point = stroke[i];
        if (lastDot != null && (point - lastDot).distance < 0.055) continue;
        canvas.drawCircle(_at(point), 6.5, dot);
        lastDot = point;
      }
      if (!started && done < stroke.length) {
        _arrows(canvas, stroke, done);
        startHere = _at(stroke[done]);
        started = true;
      } else if (done < stroke.length) {
        _arrows(canvas, stroke, done);
      }
    }
    canvas.drawPath(
      guide,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    if (startHere != null) {
      canvas.drawCircle(startHere, 18, Paint()..color = const Color(0xFFFF7A00));
    }
    for (var n = 0; n < burst.length; n++) {
      final at = _at(burst[n]);
      if (n.isEven) {
        _star(canvas, at, 16, ink);
      } else {
        canvas.drawCircle(at, 8, Paint()..color = const Color(0xFFFFB703));
      }
    }
  }

  void _star(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final angle = -math.pi / 2 + i * math.pi / 5;
      final r = i.isEven ? radius : radius * 0.45;
      final point = center + Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _arrows(Canvas canvas, List<Offset> stroke, int done) {
    if (stroke.length < 2) return;
    var traveled = 0.0;
    var nextAt = done == 0 ? 0.13 : 0.08;
    var placed = 0;
    for (var i = math.max(done + 1, 1); i < stroke.length; i++) {
      final from = stroke[i - 1];
      final to = stroke[i];
      final seg = (to - from).distance;
      if (seg == 0) continue;
      while (traveled + seg >= nextAt) {
        final t = ((nextAt - traveled) / seg).clamp(0.0, 1.0);
        final pos = Offset.lerp(from, to, t)!;
        _arrow(canvas, _at(pos), _at(to) - _at(from));
        placed++;
        nextAt += 0.2;
      }
      traveled += seg;
    }
    if (placed == 0) {
      var mid = done + ((stroke.length - done) ~/ 2);
      if (mid < done + 1) mid = done + 1;
      if (mid > stroke.length - 1) mid = stroke.length - 1;
      var before = mid - 1;
      if (before < 0) before = 0;
      _arrow(canvas, _at(stroke[mid]), _at(stroke[mid]) - _at(stroke[before]));
    }
  }

  void _arrow(Canvas canvas, Offset at, Offset direction) {
    final length = direction.distance;
    if (length < 0.001) return;
    final unit = direction / length;
    final side = Offset(-unit.dy, unit.dx);
    final tip = at + unit * 14;
    final left = at - unit * 10 + side * 9;
    final right = at - unit * 10 - side * 9;
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(left.dx, left.dy)
      ..lineTo(right.dx, right.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF1A3A5C));
  }

  @override
  bool shouldRepaint(covariant _TracePainter oldDelegate) => true;
}

List<_Glyph> _buildLetters() {
  _Glyph g(String letter, String spoken, List<List<Offset>> strokes) {
    return _Glyph(letter, spoken, strokes);
  }

  return [
    g('A', 'big A', [_line('18,92 50,8 82,92'), _line('32,56 68,56')]),
    g('a', 'little a', [_arc(46, 68, 20, 18, 20, -340), _line('66,48 66,90')]),
    g('B', 'big B', [_line('28,10 28,92'), _arc(28, 30, 34, 20, 270, 180), _arc(28, 68, 40, 24, 270, 180)]),
    g('b', 'little b', [_line('30,8 30,92'), _arc(30, 68, 30, 22, 270, 180)]),
    g('C', 'big C', [_arc(50, 50, 36, 42, 320, -280)]),
    g('c', 'little c', [_arc(48, 66, 24, 20, 320, -280)]),
    g('D', 'big D', [_line('26,10 26,92'), _arc(26, 51, 52, 41, 270, 180)]),
    g('d', 'little d', [_line('72,8 72,92'), _arc(72, 68, 30, 22, 270, -180)]),
    g('E', 'big E', [_line('78,10 24,10 24,92 78,92'), _line('24,50 66,50')]),
    g('e', 'little e', [_arc(48, 66, 24, 20, 10, -340), _line('26,66 70,66')]),
    g('F', 'big F', [_line('26,92 26,10 78,10'), _line('26,48 66,48')]),
    g('f', 'little f', [_join([_bez(64, 22, 66, 4, 26, 6, 30, 34), _line('30,34 30,92')]), _line('16,48 56,48')]),
    g('G', 'big G', [_arc(50, 50, 36, 42, 320, -320), _line('86,50 54,50')]),
    g('g', 'little g', [_arc(46, 60, 20, 16, 20, -340), _join([_line('66,46 66,82'), _arc(50, 82, 16, 14, 0, 150)])]),
    g('H', 'big H', [_line('22,8 22,92'), _line('78,8 78,92'), _line('22,50 78,50')]),
    g('h', 'little h', [_line('28,8 28,92'), _join([_arc(50, 62, 22, 16, 180, 180), _line('72,62 72,92')])]),
    g('I', 'big I', [_line('30,10 70,10'), _line('50,10 50,92'), _line('30,92 70,92')]),
    g('i', 'little i', [_arc(48, 36, 4, 4, 0, 360), _line('48,50 48,92')]),
    g('J', 'big J', [_line('32,10 74,10'), _join([_line('60,10 60,68'), _arc(42, 68, 18, 22, 0, 150)])]),
    g('j', 'little j', [_arc(52, 36, 4, 4, 0, 360), _join([_line('52,50 52,82'), _arc(38, 82, 14, 14, 0, 140)])]),
    g('K', 'big K', [_line('26,8 26,92'), _line('76,14 26,50 80,92')]),
    g('k', 'little k', [_line('30,8 30,92'), _line('68,48 30,68 72,92')]),
    g('L', 'big L', [_line('26,8 26,92 80,92')]),
    g('l', 'little l', [_join([_line('44,8 44,76'), _bez(44, 76, 44, 96, 68, 96, 76, 82)])]),
    g('M', 'big M', [_line('12,92 12,12 50,58 88,12 88,92')]),
    g('m', 'little m', [
      _line('16,46 16,92'),
      _join([_arc(34, 62, 18, 16, 180, 180), _line('52,62 52,92')]),
      _join([_arc(70, 62, 18, 16, 180, 180), _line('88,62 88,92')]),
    ]),
    g('N', 'big N', [_line('18,92 18,10 82,92 82,10')]),
    g('n', 'little n', [_line('26,46 26,92'), _join([_arc(48, 62, 22, 16, 180, 180), _line('70,62 70,92')])]),
    g('O', 'big O', [_arc(50, 50, 38, 42, 270, 360)]),
    g('o', 'little o', [_arc(48, 66, 24, 20, 270, 360)]),
    g('P', 'big P', [_line('26,92 26,10'), _arc(26, 32, 36, 22, 270, 180)]),
    g('p', 'little p', [_line('30,46 30,98'), _arc(30, 66, 30, 20, 270, 180)]),
    g('Q', 'big Q', [_arc(50, 50, 38, 42, 270, 360), _line('60,64 84,92')]),
    g('q', 'little q', [_line('70,46 70,98'), _arc(70, 66, 30, 20, 270, -180)]),
    g('R', 'big R', [_line('26,92 26,10'), _arc(26, 32, 36, 22, 270, 180), _line('42,50 82,92')]),
    g('r', 'little r', [_line('30,46 30,92'), _bez(30, 64, 30, 42, 72, 40, 76, 56)]),
    g('S', 'big S', [_join([
      _bez(76, 26, 78, 4, 18, 8, 34, 46),
      _bez(34, 46, 50, 84, 86, 62, 22, 86),
    ])]),
    g('s', 'little s', [_join([
      _bez(70, 50, 72, 36, 24, 38, 34, 64),
      _bez(34, 64, 44, 88, 78, 74, 24, 88),
    ])]),
    g('T', 'big T', [_line('16,10 84,10'), _line('50,10 50,92')]),
    g('t', 'little t', [_join([_line('44,16 44,78'), _bez(44, 78, 44, 96, 68, 96, 76, 84)]), _line('22,50 68,50')]),
    g('U', 'big U', [_join([_line('20,12 20,58'), _arc(50, 58, 30, 32, 180, 180), _line('80,58 80,12')])]),
    g('u', 'little u', [_join([_line('26,44 26,66'), _arc(48, 66, 22, 20, 180, 180), _line('70,66 70,44')])]),
    g('V', 'big V', [_line('12,10 50,92 88,10')]),
    g('v', 'little v', [_line('18,42 50,92 82,42')]),
    g('W', 'big W', [_line('8,10 28,92 50,36 72,92 92,10')]),
    g('w', 'little w', [_line('10,42 28,92 50,54 72,92 90,42')]),
    g('X', 'big X', [_line('16,10 84,92'), _line('84,10 16,92')]),
    g('x', 'little x', [_line('22,42 78,92'), _line('78,42 22,92')]),
    g('Y', 'big Y', [_line('14,10 50,48 86,10'), _line('50,48 50,92')]),
    g('y', 'little y', [_line('18,42 50,74 82,42'), _join([_line('50,74 42,90'), _arc(30, 90, 12, 12, 0, 130)])]),
    g('Z', 'big Z', [_line('16,10 84,10 16,92 84,92')]),
    g('z', 'little z', [_line('22,42 78,42 22,92 78,92')]),
  ];
}

List<Offset> _line(String spec) {
  final keys = <Offset>[];
  for (final part in spec.split(' ')) {
    if (part.isEmpty) continue;
    final xy = part.split(',');
    keys.add(Offset(double.parse(xy[0]), double.parse(xy[1])));
  }
  if (keys.isEmpty) return const [];
  Offset unit(Offset point) => Offset(point.dx / 100, point.dy / 100);
  final out = <Offset>[unit(keys.first)];
  for (var i = 0; i < keys.length - 1; i++) {
    final steps = math.max(2, ((keys[i + 1] - keys[i]).distance / 2.2).ceil());
    for (var step = 1; step <= steps; step++) {
      out.add(unit(Offset.lerp(keys[i], keys[i + 1], step / steps)!));
    }
  }
  return out;
}

List<Offset> _arc(double cx, double cy, double rx, double ry, double start, double sweep) {
  final steps = math.max(24, (sweep.abs() / 3).ceil());
  return List.generate(steps + 1, (i) {
    final deg = start + sweep * (i / steps);
    final rad = deg * math.pi / 180;
    return Offset((cx + rx * math.cos(rad)) / 100, (cy + ry * math.sin(rad)) / 100);
  });
}

List<Offset> _bez(double x0, double y0, double x1, double y1, double x2, double y2, double x3, double y3) {
  const steps = 36;
  return List.generate(steps + 1, (i) {
    final t = i / steps;
    final u = 1 - t;
    final x = u * u * u * x0 + 3 * u * u * t * x1 + 3 * u * t * t * x2 + t * t * t * x3;
    final y = u * u * u * y0 + 3 * u * u * t * y1 + 3 * u * t * t * y2 + t * t * t * y3;
    return Offset(x / 100, y / 100);
  });
}

List<Offset> _join(List<List<Offset>> parts) {
  final out = <Offset>[];
  for (final part in parts) {
    if (part.isEmpty) continue;
    if (out.isEmpty) {
      out.addAll(part);
    } else if ((out.last - part.first).distance < 0.03) {
      out.addAll(part.skip(1));
    } else {
      out.addAll(part);
    }
  }
  return out;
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
