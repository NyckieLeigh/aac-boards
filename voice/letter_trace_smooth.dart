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
                'Start at the orange dot',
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
        canvas.drawCircle(_at(stroke[done]), 16, Paint()..color = const Color(0xFFFF9F1C));
        canvas.drawCircle(_at(stroke[done]), 7, Paint()..color = Colors.white);
        started = true;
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

  @override
  bool shouldRepaint(covariant _TracePainter oldDelegate) => true;
}

List<_Glyph> _buildLetters() {
  _Glyph g(String letter, String spoken, String spec) {
    final strokes = spec.split('|').map(_stroke).toList();
    return _Glyph(letter, spoken, strokes);
  }

  return [
    g('A', 'big A', '18,92 50,8 82,92|32,56 68,56'),
    g('a', 'little a', '70,42 46,36 24,54 24,74 46,90 72,74 72,42 72,92'),
    g('B', 'big B', '26,8 26,92|26,8 58,8 76,22 76,34 58,46 26,46|26,46 64,46 82,62 82,78 62,92 26,92'),
    g('b', 'little b', '30,8 30,92|30,52 52,40 76,54 76,76 52,90 30,74'),
    g('C', 'big C', '80,22 58,8 30,16 14,40 14,64 30,88 58,94 80,80'),
    g('c', 'little c', '74,46 54,36 28,48 26,74 52,90 76,78'),
    g('D', 'big D', '26,8 26,92|26,8 62,8 86,30 86,70 62,92 26,92'),
    g('d', 'little d', '72,8 72,92|72,52 50,40 26,54 26,76 50,90 72,74'),
    g('E', 'big E', '78,8 24,8 24,92 78,92|24,50 66,50'),
    g('e', 'little e', '26,64 74,62 66,44 42,36 24,52 26,76 50,90 76,78'),
    g('F', 'big F', '26,92 26,8 78,8|26,48 66,48'),
    g('f', 'little f', '64,20 44,8 30,24 30,92|18,46 54,46'),
    g('G', 'big G', '78,22 56,8 28,16 12,42 12,66 30,90 60,94 82,76 82,54 50,54'),
    g('g', 'little g', '68,42 44,36 24,54 24,74 46,88 70,74 70,42 70,96 46,98 28,88'),
    g('H', 'big H', '22,8 22,92|78,8 78,92|22,50 78,50'),
    g('h', 'little h', '28,8 28,92|28,56 50,42 74,58 74,92'),
    g('I', 'big I', '30,8 70,8|50,8 50,92|30,92 70,92'),
    g('i', 'little i', '48,34 50,36 48,38 46,36 48,34|48,50 48,92'),
    g('J', 'big J', '30,8 74,8|64,8 64,70 52,92 28,92 16,74'),
    g('j', 'little j', '52,34 54,36 52,38 50,36 52,34|52,50 52,88 36,98 22,90'),
    g('K', 'big K', '26,8 26,92|76,12 26,50 80,92'),
    g('k', 'little k', '30,8 30,92|68,48 30,68 70,92'),
    g('L', 'big L', '26,8 26,92 80,92'),
    g('l', 'little l', '42,8 42,78 56,92 74,86'),
    g('M', 'big M', '12,92 12,12 50,58 88,12 88,92'),
    g('m', 'little m', '16,92 16,46|16,60 34,42 50,60 50,92|50,60 68,42 86,60 86,92'),
    g('N', 'big N', '18,92 18,10 82,92 82,10'),
    g('n', 'little n', '24,92 24,44|24,60 46,42 70,60 70,92'),
    g('O', 'big O', '50,8 78,18 92,50 78,84 50,94 22,84 8,50 22,18 50,8'),
    g('o', 'little o', '50,40 74,50 74,78 50,90 26,78 26,50 50,40'),
    g('P', 'big P', '26,92 26,8|26,8 64,8 82,24 64,46 26,46'),
    g('p', 'little p', '30,42 30,98|30,52 54,40 78,54 78,76 54,88 30,72'),
    g('Q', 'big Q', '50,8 78,18 92,50 78,82 50,94 22,82 8,50 22,18 50,8|58,62 86,94'),
    g('q', 'little q', '70,42 70,98|70,52 46,40 22,54 22,76 46,88 70,72'),
    g('R', 'big R', '26,92 26,8|26,8 64,8 82,24 64,46 26,46|46,46 82,92'),
    g('r', 'little r', '30,92 30,44|30,58 52,42 74,50'),
    g('S', 'big S', '76,22 54,8 28,16 18,34 36,50 66,58 82,74 70,92 40,96 18,82'),
    g('s', 'little s', '68,48 46,38 26,50 34,64 60,70 70,82 50,92 24,82'),
    g('T', 'big T', '16,8 84,8|50,8 50,92'),
    g('t', 'little t', '42,16 42,80 56,92 74,84|20,48 66,48'),
    g('U', 'big U', '18,10 18,68 34,92 66,92 82,68 82,10'),
    g('u', 'little u', '24,42 24,74 42,90 64,74 64,42 64,92'),
    g('V', 'big V', '12,10 50,92 88,10'),
    g('v', 'little v', '18,42 50,92 82,42'),
    g('W', 'big W', '8,10 28,92 50,36 72,92 92,10'),
    g('w', 'little w', '10,42 28,92 50,54 72,92 90,42'),
    g('X', 'big X', '16,10 84,92|84,10 16,92'),
    g('x', 'little x', '22,42 78,92|78,42 22,92'),
    g('Y', 'big Y', '14,10 50,48 86,10|50,48 50,92'),
    g('y', 'little y', '18,42 50,74 82,42|50,74 34,98'),
    g('Z', 'big Z', '16,10 84,10 16,92 84,92'),
    g('z', 'little z', '22,42 78,42 22,92 78,92'),
  ];
}

List<Offset> _stroke(String spec) {
  final keys = <Offset>[];
  for (final part in spec.split(' ')) {
    if (part.isEmpty) continue;
    final xy = part.split(',');
    keys.add(Offset(double.parse(xy[0]) / 100, double.parse(xy[1]) / 100));
  }
  if (keys.length < 2) return keys;
  final closed = keys.length > 3 && (keys.first - keys.last).distance < 0.03;
  if (closed) {
    return _sampleSpline(keys.sublist(0, keys.length - 1), closed: true);
  }

  final chains = <List<Offset>>[
    [keys.first],
  ];
  for (var i = 1; i < keys.length - 1; i++) {
    chains.last.add(keys[i]);
    if (_turn(keys[i - 1], keys[i], keys[i + 1]) > 1.05) {
      chains.add([keys[i]]);
    }
  }
  chains.last.add(keys.last);

  final out = <Offset>[];
  for (final chain in chains) {
    final sampled = _sampleSpline(chain, closed: false);
    if (out.isNotEmpty && sampled.isNotEmpty) {
      out.addAll(sampled.skip(1));
    } else {
      out.addAll(sampled);
    }
  }
  return out;
}

double _turn(Offset a, Offset b, Offset c) {
  final incoming = b - a;
  final outgoing = c - b;
  final left = incoming.distance;
  final right = outgoing.distance;
  if (left < 0.001 || right < 0.001) return 0;
  final dot = ((incoming.dx * outgoing.dx + incoming.dy * outgoing.dy) / (left * right)).clamp(-1.0, 1.0);
  return math.acos(dot);
}

List<Offset> _sampleSpline(List<Offset> points, {required bool closed}) {
  if (points.length < 3) return _sampleLine(points);
  final out = <Offset>[];
  final count = points.length;
  final segments = closed ? count : count - 1;
  for (var i = 0; i < segments; i++) {
    Offset at(int index) {
      if (closed) return points[(index + count) % count];
      if (index < 0) return points.first;
      if (index >= count) return points.last;
      return points[index];
    }

    final p0 = at(i - 1);
    final p1 = at(i);
    final p2 = at(i + 1);
    final p3 = at(i + 2);
    final steps = math.max(6, ((p2 - p1).distance / 0.012).ceil());
    final start = out.isEmpty ? 0 : 1;
    for (var step = start; step <= steps; step++) {
      out.add(_catmull(p0, p1, p2, p3, step / steps));
    }
  }
  return out;
}

List<Offset> _sampleLine(List<Offset> points) {
  if (points.isEmpty) return const [];
  final out = <Offset>[points.first];
  for (var i = 0; i < points.length - 1; i++) {
    final steps = math.max(2, ((points[i + 1] - points[i]).distance / 0.02).ceil());
    for (var step = 1; step <= steps; step++) {
      out.add(Offset.lerp(points[i], points[i + 1], step / steps)!);
    }
  }
  return out;
}

Offset _catmull(Offset p0, Offset p1, Offset p2, Offset p3, double t) {
  final t2 = t * t;
  final t3 = t2 * t;
  return Offset(
    0.5 * ((2 * p1.dx) + (-p0.dx + p2.dx) * t + (2 * p0.dx - 5 * p1.dx + 4 * p2.dx - p3.dx) * t2 + (-p0.dx + 3 * p1.dx - 3 * p2.dx + p3.dx) * t3),
    0.5 * ((2 * p1.dy) + (-p0.dy + p2.dy) * t + (2 * p0.dy - 5 * p1.dy + 4 * p2.dy - p3.dy) * t2 + (-p0.dy + 3 * p1.dy - 3 * p2.dy + p3.dy) * t3),
  );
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
