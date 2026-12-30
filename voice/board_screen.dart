import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/board.dart';
import '../models/word_item.dart';
import '../models/app_settings.dart';
import '../services/storage_service.dart';
import '../services/tts_service.dart';
import '../services/voice_clip_service.dart';
import '../widgets/board_grid.dart';
import '../widgets/library_picture.dart';
import '../widgets/pin_dialog.dart';
import 'board_editor_screen.dart';

/// The sentence stays when you switch boards, until Speak is finished or it is cleared.
class SentenceStrip {
  static final List<WordItem> words = [];
}

class BoardScreen extends StatefulWidget {
  final Board board;

  const BoardScreen({super.key, required this.board});

  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  late Board _currentBoard;
  double _sizeMultiplier = 1.0;
  AppSettings? _settings;
  final ScrollController _stripScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _currentBoard = widget.board;
    _loadSettings();
  }

  @override
  void dispose() {
    _stripScroll.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final settings = await context.read<StorageService>().loadSettings();
    if (mounted) {
      setState(() {
        _settings = settings;
        _sizeMultiplier = settings.buttonSizeMultiplier;
      });
    }
  }

  Future<void> _sayWord(WordItem word) async {
    final tts = context.read<TtsService>();
    final voice = context.read<VoiceClipService>();
    await voice.stop();
    await tts.stop();
    final played = await voice.play(word.audioPath);
    if (!played) {
      await tts.speak(word.label);
    }
  }

  Future<void> _addWord(WordItem word) async {
    setState(() => SentenceStrip.words.add(word));
    _scrollStripToEnd();
    await _sayWord(word);
  }

  Future<void> _speakSentence() async {
    final text = SentenceStrip.words.map((w) => w.label).join(' ').trim();
    if (text.isEmpty) return;
    final tts = context.read<TtsService>();
    final voice = context.read<VoiceClipService>();
    await voice.stop();
    await tts.stop();
    await tts.speak(text);
  }

  void _deleteLast() {
    if (SentenceStrip.words.isEmpty) return;
    setState(() => SentenceStrip.words.removeLast());
  }

  void _clearSentence() {
    if (SentenceStrip.words.isEmpty) return;
    setState(SentenceStrip.words.clear);
  }

  void _scrollStripToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_stripScroll.hasClients) return;
      _stripScroll.animateTo(
        _stripScroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _typeWord() async {
    final controller = TextEditingController();
    final typed = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Type'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Type a word'),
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
    if (typed == null || typed.isEmpty) return;
    await _addWord(WordItem(label: typed));
  }

  Future<void> _openEditor() async {
    if (_settings?.childLockEnabled == true) {
      final ok = await PinDialog.show(
        context,
        correctPin: _settings!.parentPin,
        title: 'Edit Board',
        subtitle: 'Parent PIN required to edit',
      );
      if (!ok || !mounted) return;
    }

    final updated = await Navigator.push<Board>(
      context,
      MaterialPageRoute(
        builder: (_) => BoardEditorScreen(board: _currentBoard),
      ),
    );

    if (updated != null && mounted) {
      setState(() => _currentBoard = updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = SentenceStrip.words;
    final hasSentence = words.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(_currentBoard.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit board',
            onPressed: _openEditor,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            height: 108,
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E7),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFC4A46A), width: 3),
            ),
            child: hasSentence
                ? ListView.builder(
                    controller: _stripScroll,
                    scrollDirection: Axis.horizontal,
                    itemCount: words.length,
                    itemBuilder: (context, index) {
                      final word = words[index];
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _SentenceChip(word: word),
                      );
                    },
                  )
                : const Center(
                    child: Text(
                      'Tap pictures to build a sentence',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF8A7355),
                      ),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: FilledButton.icon(
                    onPressed: hasSentence ? _speakSentence : null,
                    icon: const Icon(Icons.volume_up),
                    label: const Text('Speak'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2E7D32),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFD7D2C8),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      textStyle: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: _typeWord,
                    icon: const Icon(Icons.keyboard),
                    label: const Text('Type'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF2A241C),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: hasSentence ? _deleteLast : null,
                  icon: const Icon(Icons.backspace_outlined),
                  tooltip: 'Delete last word',
                  iconSize: 28,
                ),
                IconButton.filledTonal(
                  onPressed: hasSentence ? _clearSentence : null,
                  icon: const Icon(Icons.close),
                  tooltip: 'Clear sentence',
                  iconSize: 28,
                ),
              ],
            ),
          ),
          Expanded(
            child: BoardGrid(
              words: _currentBoard.words,
              sizeMultiplier: _sizeMultiplier,
              onWordTap: (word) {
                _addWord(word);
              },
              onWordLongPress: (word) {
                _addWord(word);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SentenceChip extends StatelessWidget {
  final WordItem word;

  const _SentenceChip({required this.word});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 84,
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFC4A46A), width: 2),
      ),
      child: Column(
        children: [
          Expanded(child: _chipPicture(word)),
          const SizedBox(height: 2),
          Text(
            word.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Color(0xFF2A241C),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipPicture(WordItem word) {
    final path = word.imagePath;
    if (path != null && path.isNotEmpty && File(path).existsSync()) {
      return Image.file(File(path), fit: BoxFit.contain);
    }
    final id = word.libraryId;
    if (id != null && id.isNotEmpty) {
      return Image.asset(
        'assets/symbols/$id.jpg',
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => LibraryPicture(libraryId: id),
      );
    }
    return const Icon(Icons.chat_bubble_outline, color: Color(0xFF8A7355));
  }
}
