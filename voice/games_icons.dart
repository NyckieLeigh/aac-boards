import 'package:flutter/material.dart';
import '../models/board.dart';
import '../models/word_item.dart';
import 'balloon_game_screen.dart';
import 'color_match_screen.dart';
import 'letter_trace_screen.dart';
import 'picture_match_screen.dart';
import 'shape_match_screen.dart';
import 'spelling_game_screen.dart';

class GamesScreen extends StatelessWidget {
  final Board board;

  const GamesScreen({super.key, required this.board});

  @override
  Widget build(BuildContext context) {
    final games = List<WordItem>.from(board.words)
      ..sort((a, b) => a.order.compareTo(b.order));
    final wide = MediaQuery.of(context).size.width > 700;

    return Scaffold(
      appBar: AppBar(
        title: Text(_title(board.level)),
      ),
      body: games.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Text(
                  'More games are coming.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF8A7355),
                  ),
                ),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: wide ? 3 : 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 0.9,
              ),
              itemCount: games.length,
              itemBuilder: (context, index) {
                final game = games[index];
                return _GameCard(
                  label: game.label,
                  category: game.category,
                  onTap: () => _open(context, game),
                );
              },
            ),
    );
  }

  void _open(BuildContext context, WordItem game) {
    if (game.id == 'game_balloons' || game.category == 'balloons') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const BalloonGameScreen()),
      );
      return;
    }
    if (game.id == 'game_spelling' || game.category == 'spelling') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SpellingGameScreen()),
      );
      return;
    }
    if (game.id == 'game_tracing' || game.category == 'tracing') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LetterTraceScreen()),
      );
      return;
    }
    if (game.id == 'game_colors' || game.category == 'colors') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ColorMatchScreen()),
      );
      return;
    }
    if (game.id == 'game_shapes' || game.category == 'shapes') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ShapeMatchScreen()),
      );
      return;
    }
    if (game.id == 'game_pictures' || game.category == 'pictures') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PictureMatchScreen()),
      );
    }
  }

  String _title(String level) {
    switch (level) {
      case 'growing':
        return 'Growing Games';
      case 'expanding':
        return 'Expanding Games';
      default:
        return 'Early Games';
    }
  }
}

class _GameCard extends StatelessWidget {
  final String label;
  final String? category;
  final VoidCallback onTap;

  const _GameCard({
    required this.label,
    required this.onTap,
    this.category,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _fill,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: _edge, width: 3),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(child: _badge),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2A241C),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color get _fill {
    switch (category) {
      case 'spelling':
        return const Color(0xFFFFE08A);
      case 'tracing':
        return const Color(0xFFB6F2C4);
      case 'colors':
        return const Color(0xFFFFC2D4);
      case 'shapes':
        return const Color(0xFFE4D4FF);
      case 'pictures':
        return const Color(0xFFFFE0B2);
      default:
        return const Color(0xFF9AD7FF);
    }
  }

  Color get _edge {
    switch (category) {
      case 'spelling':
        return const Color(0xFFE09020);
      case 'tracing':
        return const Color(0xFF1E9B4A);
      case 'colors':
        return const Color(0xFFD23B6E);
      case 'shapes':
        return const Color(0xFF7B3FF2);
      case 'pictures':
        return const Color(0xFFE07A2F);
      default:
        return const Color(0xFF1A6FA8);
    }
  }

  Widget get _badge {
    switch (category) {
      case 'spelling':
        return const _LetterBadge();
      case 'tracing':
        return const _TraceBadge();
      case 'colors':
        return const _ColorBadge();
      case 'shapes':
        return const _ShapeBadge();
      case 'pictures':
        return const _PictureBadge();
      default:
        return const _BalloonBadge();
    }
  }
}

class _LetterBadge extends StatelessWidget {
  const _LetterBadge();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        var tile = constraints.maxHeight * 0.82;
        final cap = constraints.maxWidth / 3.4;
        if (tile > cap) tile = cap;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _LetterTile('A', const Color(0xFFFF5A7A), tile),
            SizedBox(width: tile * 0.12),
            _LetterTile('B', const Color(0xFF4D96FF), tile),
            SizedBox(width: tile * 0.12),
            _LetterTile('C', const Color(0xFF6BCB77), tile),
          ],
        );
      },
    );
  }
}

class _LetterTile extends StatelessWidget {
  final String letter;
  final Color color;
  final double size;

  const _LetterTile(this.letter, this.color, this.size);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size * 0.22),
        border: Border.all(color: Colors.black, width: 3),
      ),
      child: Text(
        letter,
        style: TextStyle(
          fontSize: size * 0.58,
          fontWeight: FontWeight.w900,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _TraceBadge extends StatelessWidget {
  const _TraceBadge();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: FittedBox(
        fit: BoxFit.contain,
        child: Text(
          'Aa',
          style: TextStyle(
            fontSize: 120,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1E9B4A),
          ),
        ),
      ),
    );
  }
}

class _PictureBadge extends StatelessWidget {
  const _PictureBadge();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        var size = constraints.maxHeight * 0.78;
        final cap = constraints.maxWidth / 2.5;
        if (size > cap) size = cap;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.pets, color: const Color(0xFFE07A2F), size: size),
            SizedBox(width: size * 0.16),
            Icon(Icons.wb_sunny, color: const Color(0xFFFFC107), size: size),
          ],
        );
      },
    );
  }
}

class _ShapeBadge extends StatelessWidget {
  const _ShapeBadge();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        var size = constraints.maxHeight * 0.72;
        final cap = constraints.maxWidth / 3.5;
        if (size > cap) size = cap;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.circle, color: const Color(0xFFE23B3B), size: size),
            SizedBox(width: size * 0.12),
            Icon(Icons.square, color: const Color(0xFF2F6BFF), size: size),
            SizedBox(width: size * 0.12),
            Icon(Icons.star, color: const Color(0xFFFFC107), size: size),
          ],
        );
      },
    );
  }
}

class _ColorBadge extends StatelessWidget {
  const _ColorBadge();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        var size = constraints.maxHeight * 0.62;
        final cap = constraints.maxWidth / 3.6;
        if (size > cap) size = cap;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _Dot(const Color(0xFFE23B3B), size),
            SizedBox(width: size * 0.18),
            _Dot(const Color(0xFF2F6BFF), size),
            SizedBox(width: size * 0.18),
            _Dot(const Color(0xFFFFD23F), size),
          ],
        );
      },
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  final double size;

  const _Dot(this.color, this.size);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black, width: 3),
      ),
    );
  }
}

class _BalloonBadge extends StatelessWidget {
  const _BalloonBadge();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BadgePainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _BadgePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.42);
    final w = size.shortestSide * 0.46;
    final h = w * 1.25;
    final body = Paint()..color = const Color(0xFFFF5A7A);
    canvas.drawOval(Rect.fromCenter(center: c, width: w, height: h), body);
    canvas.drawOval(
      Rect.fromCenter(
        center: c.translate(-w * 0.16, -h * 0.16),
        width: w * 0.22,
        height: h * 0.28,
      ),
      Paint()..color = const Color(0xFFFFD0DA),
    );
    final knot = Path()
      ..moveTo(c.dx, c.dy + h / 2)
      ..lineTo(c.dx - 7, c.dy + h / 2 + 10)
      ..lineTo(c.dx + 7, c.dy + h / 2 + 10)
      ..close();
    canvas.drawPath(knot, body);
    final string = Path()
      ..moveTo(c.dx, c.dy + h / 2 + 10)
      ..quadraticBezierTo(
        c.dx + 16,
        c.dy + h / 2 + 28,
        c.dx - 4,
        c.dy + h / 2 + 46,
      );
    canvas.drawPath(
      string,
      Paint()
        ..color = const Color(0xFF2A241C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}