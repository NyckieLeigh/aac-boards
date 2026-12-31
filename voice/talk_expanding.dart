import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/word_item.dart';
import '../services/tts_service.dart';
import 'board_screen.dart';

class TalkBoardScreen extends StatefulWidget {
  final String stage;

  const TalkBoardScreen({super.key, this.stage = 'early'});

  @override
  State<TalkBoardScreen> createState() => _TalkBoardScreenState();
}

class _TalkWord {
  final String label;
  final Color color;
  final Color ink;

  const _TalkWord(this.label, this.color, this.ink);
}

class _TalkBoardScreenState extends State<TalkBoardScreen> {
  static const _yellow = Color(0xFFFFE14A);
  static const _green = Color(0xFF7DDE8A);
  static const _orange = Color(0xFFFFB35A);
  static const _blue = Color(0xFF8EC5FF);
  static const _pink = Color(0xFFFF9EC8);
  static const _purple = Color(0xFFD7C6F5);
  static const _mint = Color(0xFFB7F0D8);
  static const _white = Color(0xFFFFF8E7);
  static const _ink = Color(0xFF1A1A1A);

  static const _youngWords = <_TalkWord>[
    _TalkWord('I', _yellow, _ink),
    _TalkWord('you', _yellow, _ink),
    _TalkWord('me', _yellow, _ink),
    _TalkWord('my', _yellow, _ink),
    _TalkWord('mine', _yellow, _ink),
    _TalkWord('we', _yellow, _ink),
    _TalkWord('it', _yellow, _ink),
    _TalkWord('want', _green, _ink),
    _TalkWord('go', _green, _ink),
    _TalkWord('stop', _green, _ink),
    _TalkWord('like', _green, _ink),
    _TalkWord('love', _green, _ink),
    _TalkWord('eat', _green, _ink),
    _TalkWord('drink', _green, _ink),
    _TalkWord('play', _green, _ink),
    _TalkWord('help', _green, _ink),
    _TalkWord('see', _green, _ink),
    _TalkWord('look', _green, _ink),
    _TalkWord('come', _green, _ink),
    _TalkWord('open', _green, _ink),
    _TalkWord('sleep', _green, _ink),
    _TalkWord('sit', _green, _ink),
    _TalkWord('hug', _green, _ink),
    _TalkWord('get', _green, _ink),
    _TalkWord('mom', _orange, _ink),
    _TalkWord('dad', _orange, _ink),
    _TalkWord('baby', _orange, _ink),
    _TalkWord('dog', _orange, _ink),
    _TalkWord('dogs', _orange, _ink),
    _TalkWord('cat', _orange, _ink),
    _TalkWord('ball', _orange, _ink),
    _TalkWord('car', _orange, _ink),
    _TalkWord('book', _orange, _ink),
    _TalkWord('milk', _orange, _ink),
    _TalkWord('water', _orange, _ink),
    _TalkWord('juice', _orange, _ink),
    _TalkWord('cookie', _orange, _ink),
    _TalkWord('apple', _orange, _ink),
    _TalkWord('cup', _orange, _ink),
    _TalkWord('shoes', _orange, _ink),
    _TalkWord('home', _orange, _ink),
    _TalkWord('big', _blue, _ink),
    _TalkWord('little', _blue, _ink),
    _TalkWord('more', _blue, _ink),
    _TalkWord('good', _blue, _ink),
    _TalkWord('hot', _blue, _ink),
    _TalkWord('all done', _blue, _ink),
    _TalkWord('up', _mint, _ink),
    _TalkWord('down', _mint, _ink),
    _TalkWord('in', _mint, _ink),
    _TalkWord('out', _mint, _ink),
    _TalkWord('on', _mint, _ink),
    _TalkWord('yes', _pink, _ink),
    _TalkWord('no', _pink, _ink),
    _TalkWord('please', _pink, _ink),
    _TalkWord('hi', _pink, _ink),
    _TalkWord('bye', _pink, _ink),
    _TalkWord('thank you', _pink, _ink),
    _TalkWord('a', _white, _ink),
    _TalkWord('the', _white, _ink),
    _TalkWord('to', _white, _ink),
  ];

  static const _olderWords = <_TalkWord>[
    _TalkWord('I', _yellow, _ink),
    _TalkWord('you', _yellow, _ink),
    _TalkWord('me', _yellow, _ink),
    _TalkWord('my', _yellow, _ink),
    _TalkWord('mine', _yellow, _ink),
    _TalkWord('we', _yellow, _ink),
    _TalkWord('he', _yellow, _ink),
    _TalkWord('she', _yellow, _ink),
    _TalkWord('they', _yellow, _ink),
    _TalkWord('it', _yellow, _ink),
    _TalkWord('want', _green, _ink),
    _TalkWord('need', _green, _ink),
    _TalkWord('go', _green, _ink),
    _TalkWord('stop', _green, _ink),
    _TalkWord('like', _green, _ink),
    _TalkWord('love', _green, _ink),
    _TalkWord('eat', _green, _ink),
    _TalkWord('drink', _green, _ink),
    _TalkWord('play', _green, _ink),
    _TalkWord('help', _green, _ink),
    _TalkWord('see', _green, _ink),
    _TalkWord('look', _green, _ink),
    _TalkWord('come', _green, _ink),
    _TalkWord('open', _green, _ink),
    _TalkWord('sleep', _green, _ink),
    _TalkWord('sit', _green, _ink),
    _TalkWord('hug', _green, _ink),
    _TalkWord('get', _green, _ink),
    _TalkWord('put', _green, _ink),
    _TalkWord('make', _green, _ink),
    _TalkWord('read', _green, _ink),
    _TalkWord('share', _green, _ink),
    _TalkWord('wait', _green, _ink),
    _TalkWord('run', _green, _ink),
    _TalkWord('turn', _green, _ink),
    _TalkWord('wash', _green, _ink),
    _TalkWord('mom', _orange, _ink),
    _TalkWord('dad', _orange, _ink),
    _TalkWord('baby', _orange, _ink),
    _TalkWord('friend', _orange, _ink),
    _TalkWord('teacher', _orange, _ink),
    _TalkWord('brother', _orange, _ink),
    _TalkWord('sister', _orange, _ink),
    _TalkWord('dog', _orange, _ink),
    _TalkWord('cat', _orange, _ink),
    _TalkWord('ball', _orange, _ink),
    _TalkWord('car', _orange, _ink),
    _TalkWord('book', _orange, _ink),
    _TalkWord('school', _orange, _ink),
    _TalkWord('home', _orange, _ink),
    _TalkWord('park', _orange, _ink),
    _TalkWord('milk', _orange, _ink),
    _TalkWord('water', _orange, _ink),
    _TalkWord('snack', _orange, _ink),
    _TalkWord('bathroom', _orange, _ink),
    _TalkWord('shoes', _orange, _ink),
    _TalkWord('big', _blue, _ink),
    _TalkWord('little', _blue, _ink),
    _TalkWord('more', _blue, _ink),
    _TalkWord('good', _blue, _ink),
    _TalkWord('bad', _blue, _ink),
    _TalkWord('hot', _blue, _ink),
    _TalkWord('cold', _blue, _ink),
    _TalkWord('fast', _blue, _ink),
    _TalkWord('slow', _blue, _ink),
    _TalkWord('funny', _blue, _ink),
    _TalkWord('all done', _blue, _ink),
    _TalkWord('not', _blue, _ink),
    _TalkWord('up', _mint, _ink),
    _TalkWord('down', _mint, _ink),
    _TalkWord('in', _mint, _ink),
    _TalkWord('out', _mint, _ink),
    _TalkWord('on', _mint, _ink),
    _TalkWord('under', _mint, _ink),
    _TalkWord('here', _mint, _ink),
    _TalkWord('there', _mint, _ink),
    _TalkWord('now', _mint, _ink),
    _TalkWord('later', _mint, _ink),
    _TalkWord('today', _mint, _ink),
    _TalkWord('yes', _pink, _ink),
    _TalkWord('no', _pink, _ink),
    _TalkWord('please', _pink, _ink),
    _TalkWord('hi', _pink, _ink),
    _TalkWord('bye', _pink, _ink),
    _TalkWord('thank you', _pink, _ink),
    _TalkWord('sorry', _pink, _ink),
    _TalkWord('excuse me', _pink, _ink),
    _TalkWord('what', _purple, _ink),
    _TalkWord('where', _purple, _ink),
    _TalkWord('who', _purple, _ink),
    _TalkWord('why', _purple, _ink),
    _TalkWord('when', _purple, _ink),
    _TalkWord('a', _white, _ink),
    _TalkWord('the', _white, _ink),
    _TalkWord('to', _white, _ink),
    _TalkWord('and', _white, _ink),
    _TalkWord('because', _white, _ink),
    _TalkWord("don't", _white, _ink),
  ];

  static const _expandingWords = <_TalkWord>[
    _TalkWord('I', _yellow, _ink),
    _TalkWord('you', _yellow, _ink),
    _TalkWord('we', _yellow, _ink),
    _TalkWord('they', _yellow, _ink),
    _TalkWord('he', _yellow, _ink),
    _TalkWord('she', _yellow, _ink),
    _TalkWord('my', _yellow, _ink),
    _TalkWord('mine', _yellow, _ink),
    _TalkWord('I want', _green, _ink),
    _TalkWord('I need', _green, _ink),
    _TalkWord('I like', _green, _ink),
    _TalkWord("I don't like", _green, _ink),
    _TalkWord('can I', _green, _ink),
    _TalkWord('I can', _green, _ink),
    _TalkWord("I can't", _green, _ink),
    _TalkWord("let's go", _green, _ink),
    _TalkWord('help me', _green, _ink),
    _TalkWord('stop', _green, _ink),
    _TalkWord('wait', _green, _ink),
    _TalkWord('I think', _green, _ink),
    _TalkWord('I know', _green, _ink),
    _TalkWord("I don't know", _green, _ink),
    _TalkWord('let me try', _green, _ink),
    _TalkWord('school', _orange, _ink),
    _TalkWord('home', _orange, _ink),
    _TalkWord('friend', _orange, _ink),
    _TalkWord('teacher', _orange, _ink),
    _TalkWord('my class', _orange, _ink),
    _TalkWord('outside', _orange, _ink),
    _TalkWord('homework', _orange, _ink),
    _TalkWord('game', _orange, _ink),
    _TalkWord('book', _orange, _ink),
    _TalkWord('snack', _orange, _ink),
    _TalkWord('bathroom', _orange, _ink),
    _TalkWord('computer', _orange, _ink),
    _TalkWord('happy', _blue, _ink),
    _TalkWord('sad', _blue, _ink),
    _TalkWord('mad', _blue, _ink),
    _TalkWord('scared', _blue, _ink),
    _TalkWord('tired', _blue, _ink),
    _TalkWord('bored', _blue, _ink),
    _TalkWord('excited', _blue, _ink),
    _TalkWord('hungry', _blue, _ink),
    _TalkWord('hurt', _blue, _ink),
    _TalkWord("it's not fair", _blue, _ink),
    _TalkWord("that's funny", _blue, _ink),
    _TalkWord('now', _mint, _ink),
    _TalkWord('later', _mint, _ink),
    _TalkWord('today', _mint, _ink),
    _TalkWord('tomorrow', _mint, _ink),
    _TalkWord('yesterday', _mint, _ink),
    _TalkWord('after school', _mint, _ink),
    _TalkWord('at home', _mint, _ink),
    _TalkWord('yes please', _pink, _ink),
    _TalkWord('no thank you', _pink, _ink),
    _TalkWord('thank you', _pink, _ink),
    _TalkWord("I'm sorry", _pink, _ink),
    _TalkWord('excuse me', _pink, _ink),
    _TalkWord("that's okay", _pink, _ink),
    _TalkWord('please stop', _pink, _ink),
    _TalkWord('good job', _pink, _ink),
    _TalkWord('what happened', _purple, _ink),
    _TalkWord('where is it', _purple, _ink),
    _TalkWord('who is it', _purple, _ink),
    _TalkWord('why', _purple, _ink),
    _TalkWord('when', _purple, _ink),
    _TalkWord('how', _purple, _ink),
    _TalkWord('can you help', _purple, _ink),
    _TalkWord('because', _white, _ink),
    _TalkWord('and', _white, _ink),
    _TalkWord('but', _white, _ink),
    _TalkWord('so', _white, _ink),
    _TalkWord('if', _white, _ink),
    _TalkWord('then', _white, _ink),
    _TalkWord('or', _white, _ink),
  ];

  List<_TalkWord> get _words {
    switch (widget.stage) {
      case 'growing':
        return _olderWords;
      case 'expanding':
        return _expandingWords;
      default:
        return _youngWords;
    }
  }

  final ScrollController _stripScroll = ScrollController();

  @override
  void dispose() {
    _stripScroll.dispose();
    super.dispose();
  }

  Future<void> _speak(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || !mounted) return;
    await context.read<TtsService>().speak(trimmed);
  }

  Future<void> _add(String label) async {
    setState(() {
      SentenceStrip.words.add(WordItem(label: label));
    });
    _scrollStrip();
    await _speak(label);
  }

  Future<void> _speakSentence() async {
    final text = SentenceStrip.words.map((word) => word.label).join(' ');
    await _speak(text);
  }

  void _deleteLast() {
    if (SentenceStrip.words.isEmpty) return;
    setState(SentenceStrip.words.removeLast);
  }

  void _clear() {
    if (SentenceStrip.words.isEmpty) return;
    setState(SentenceStrip.words.clear);
  }

  void _scrollStrip() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_stripScroll.hasClients) return;
      _stripScroll.animateTo(
        _stripScroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _everyWord() async {
    final controller = TextEditingController();
    final typed = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Every word'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          decoration: const InputDecoration(hintText: 'Type any word'),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (typed == null || typed.isEmpty || !mounted) return;
    final parts = typed.split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    setState(() {
      for (final part in parts) {
        SentenceStrip.words.add(WordItem(label: part));
      }
    });
    _scrollStrip();
    await _speak(typed);
  }

  @override
  Widget build(BuildContext context) {
    final words = SentenceStrip.words;
    final hasSentence = words.isNotEmpty;
    final wide = MediaQuery.of(context).size.width > 700;

    return Scaffold(
      backgroundColor: const Color(0xFFEAF4FF),
      appBar: AppBar(title: const Text('Talk')),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              height: 92,
              margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.black, width: 3),
              ),
              child: hasSentence
                  ? ListView.separated(
                      controller: _stripScroll,
                      scrollDirection: Axis.horizontal,
                      itemCount: words.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        return Center(
                          child: Text(
                            words[index].label,
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                        );
                      },
                    )
                  : const Center(
                      child: Text(
                        'Tap words to build a sentence',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF5C6B7A),
                        ),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: _BarButton(
                      label: 'Speak',
                      color: const Color(0xFF2E7D32),
                      ink: Colors.white,
                      icon: Icons.volume_up,
                      onTap: hasSentence ? _speakSentence : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _BarButton(
                    label: 'Delete',
                    color: const Color(0xFFFFE14A),
                    ink: _ink,
                    icon: Icons.backspace_outlined,
                    onTap: hasSentence ? _deleteLast : null,
                  ),
                  const SizedBox(width: 8),
                  _BarButton(
                    label: 'Clear',
                    color: const Color(0xFFFF8A80),
                    ink: _ink,
                    icon: Icons.close,
                    onTap: hasSentence ? _clear : null,
                  ),
                ],
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: wide ? 8 : 5,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 6,
                  childAspectRatio: wide ? 1.35 : 1.23,
                ),
                itemCount: _words.length,
                itemBuilder: (context, index) {
                  final word = _words[index];
                  return _CoreButton(
                    label: word.label,
                    color: word.color,
                    ink: word.ink,
                    onTap: () => _add(word.label),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: _CoreButton(
                label: 'Every word',
                color: const Color(0xFF1A3A5C),
                ink: Colors.white,
                icon: Icons.keyboard,
                onTap: _everyWord,
                height: 54,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  final String label;
  final Color color;
  final Color ink;
  final IconData icon;
  final VoidCallback? onTap;

  const _BarButton({
    required this.label,
    required this.color,
    required this.ink,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled ? color : const Color(0xFFD7D2C8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black, width: 3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: enabled ? ink : const Color(0xFF6E675C), size: 26),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: enabled ? ink : const Color(0xFF6E675C),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoreButton extends StatelessWidget {
  final String label;
  final Color color;
  final Color ink;
  final VoidCallback onTap;
  final IconData? icon;
  final double? height;

  const _CoreButton({
    required this.label,
    required this.color,
    required this.ink,
    required this.onTap,
    this.icon,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.black, width: 3),
          boxShadow: const [
            BoxShadow(color: Color(0x33000000), blurRadius: 0, offset: Offset(0, 4)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, color: ink, size: 32),
              const SizedBox(width: 8),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: height != null ? 22 : (label.contains(' ') ? 16 : 21),
                  fontWeight: FontWeight.w900,
                  color: ink,
                  height: 1.05,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
