import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/board.dart';
import '../models/word_item.dart';
import '../models/app_settings.dart';
import '../services/storage_service.dart';
import '../widgets/pin_dialog.dart';
import 'board_screen.dart';
import 'games_screen.dart';
import 'parent_zone_screen.dart';
import 'settings_screen.dart';
import 'talk_board_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onSettingsChanged;

  const HomeScreen({super.key, this.onSettingsChanged});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Board> _boards = [];
  String _selectedLevel = 'early';
  bool _loading = true;
  AppSettings? _settings;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final storage = context.read<StorageService>();
    final boards = await storage.loadBoards();
    await _ensureGameBoards(storage, boards);
    final settings = await storage.loadSettings();

    if (mounted) {
      setState(() {
        _boards = boards;
        _selectedLevel = settings.currentLevel;
        _settings = settings;
        _loading = false;
      });
    }
  }

  /// Games is its own board on every level. Balloon Pop is stored only on Early.
  Future<void> _ensureGameBoards(StorageService storage, List<Board> boards) async {
    var changed = false;

    Board? byId(String id) {
      for (final board in boards) {
        if (board.id == id) return board;
      }
      return null;
    }

    void addBoard(Board board) {
      if (byId(board.id) != null) return;
      boards.add(board);
      changed = true;
    }

    addBoard(Board(
      id: 'games_early',
      name: 'Games',
      level: 'early',
      order: -1,
      words: [
        WordItem(
          id: 'game_balloons',
          label: 'Balloons',
          category: 'balloons',
          order: 0,
        ),
        WordItem(
          id: 'game_spelling',
          label: 'Spelling',
          category: 'spelling',
          order: 1,
        ),
        WordItem(
          id: 'game_tracing',
          label: 'Tracing',
          category: 'tracing',
          order: 2,
        ),
        WordItem(
          id: 'game_colors',
          label: 'Colors',
          category: 'colors',
          order: 3,
        ),
        WordItem(
          id: 'game_shapes',
          label: 'Shapes',
          category: 'shapes',
          order: 4,
        ),
        WordItem(
          id: 'game_pictures',
          label: 'Pictures',
          category: 'pictures',
          order: 5,
        ),
      ],
    ));
    addBoard(Board(
      id: 'games_growing',
      name: 'Games',
      level: 'growing',
      order: -1,
    ));
    addBoard(Board(
      id: 'games_expanding',
      name: 'Games',
      level: 'expanding',
      order: -1,
    ));

    for (final level in ['early', 'growing', 'expanding']) {
      addBoard(Board(
        id: 'talk_$level',
        name: 'Talk',
        level: level,
        order: -2,
      ));
    }

    final early = byId('games_early');
    if (early != null && !early.words.any((word) => word.id == 'game_balloons')) {
      early.words.add(WordItem(
        id: 'game_balloons',
        label: 'Balloons',
        category: 'balloons',
        order: 0,
      ));
      changed = true;
    }
    if (early != null && !early.words.any((word) => word.id == 'game_spelling')) {
      early.words.add(WordItem(
        id: 'game_spelling',
        label: 'Spelling',
        category: 'spelling',
        order: 1,
      ));
      changed = true;
    }
    if (early != null && !early.words.any((word) => word.id == 'game_tracing')) {
      early.words.add(WordItem(
        id: 'game_tracing',
        label: 'Tracing',
        category: 'tracing',
        order: 2,
      ));
      changed = true;
    }
    if (early != null && !early.words.any((word) => word.id == 'game_colors')) {
      early.words.add(WordItem(
        id: 'game_colors',
        label: 'Colors',
        category: 'colors',
        order: 3,
      ));
      changed = true;
    }
    if (early != null && !early.words.any((word) => word.id == 'game_shapes')) {
      early.words.add(WordItem(
        id: 'game_shapes',
        label: 'Shapes',
        category: 'shapes',
        order: 4,
      ));
      changed = true;
    }
    if (early != null && !early.words.any((word) => word.id == 'game_pictures')) {
      early.words.add(WordItem(
        id: 'game_pictures',
        label: 'Pictures',
        category: 'pictures',
        order: 5,
      ));
      changed = true;
    }
    if (early != null) {
      final before = early.words.length;
      early.words.removeWhere((word) => word.id == 'game_numbers');
      if (early.words.length != before) changed = true;
    }

    if (changed) await storage.saveBoards(boards);
  }

  /// Returns true if the user is allowed to proceed (lock off or correct PIN).
  Future<bool> _requireParentPin({String title = 'Parent PIN Required'}) async {
    if (_settings == null || !_settings!.childLockEnabled) {
      return true;
    }

    final ok = await PinDialog.show(
      context,
      correctPin: _settings!.parentPin,
      title: title,
      subtitle: 'Enter the parent PIN to continue',
    );
    return ok;
  }

  Future<void> _openParentZone() async {
    final allowed = await _requireParentPin(title: 'Enter Parent Zone');
    if (!allowed || !mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ParentZoneScreen()),
    );
    await _loadData();
    widget.onSettingsChanged?.call();
  }

  Future<void> _openSettings() async {
    final allowed = await _requireParentPin(title: 'Settings Locked');
    if (!allowed || !mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
    await _loadData();
    widget.onSettingsChanged?.call();
  }

  Future<void> _handleExitAttempt() async {
    if (_settings?.childLockEnabled == true &&
        _settings?.requirePinToExit == true) {
      final ok = await _requireParentPin(title: 'Exit App');
      if (ok && mounted) {
        Navigator.of(context).maybePop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _boards
        .where((b) => b.level == _selectedLevel || b.level == 'all')
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    final lockActive = _settings?.childLockEnabled == true &&
        _settings?.requirePinToExit == true;

    return PopScope(
      canPop: !lockActive,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          await _handleExitAttempt();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Word Boards'),
          actions: [
            IconButton(
              icon: const Icon(Icons.family_restroom),
              tooltip: 'Parent Zone',
              onPressed: _openParentZone,
            ),
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: _openSettings,
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'early', label: Text('Early')),
                        ButtonSegment(
                            value: 'growing', label: Text('Growing')),
                        ButtonSegment(
                            value: 'expanding', label: Text('Expanding')),
                      ],
                      selected: {_selectedLevel},
                      onSelectionChanged: (newSelection) async {
                        setState(() {
                          _selectedLevel = newSelection.first;
                        });
                        final storage = context.read<StorageService>();
                        final settings = await storage.loadSettings();
                        await storage.saveSettings(
                          settings.copyWith(currentLevel: _selectedLevel),
                        );
                      },
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(
                            child: Text('No boards for this level yet.'),
                          )
                        : GridView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount:
                                  MediaQuery.of(context).size.width > 700 ? 3 : 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.78,
                            ),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final board = filtered[index];
                              return _BoardChoice(
                                board: board,
                                onTap: () {
                                  final isGames = board.id.startsWith('games_');
                                  final isTalk = board.id.startsWith('talk_');
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) {
                                        if (isGames) return GamesScreen(board: board);
                                        if (isTalk) {
                                          final stage = board.id.startsWith('talk_')
                                              ? board.id.substring('talk_'.length)
                                              : 'early';
                                          return TalkBoardScreen(stage: stage);
                                        }
                                        return BoardScreen(board: board);
                                      },
                                    ),
                                  ).then((_) => _loadData());
                                },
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

class _BoardChoice extends StatelessWidget {
  final Board board;
  final VoidCallback onTap;

  const _BoardChoice({required this.board, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fill = _colorForBoard(board.name);
    final edge = HSLColor.fromColor(fill)
        .withLightness(
          (HSLColor.fromColor(fill).lightness * 0.62).clamp(0.18, 0.55),
        )
        .toColor();
    final letter = _initials(board.name);

    return Material(
      color: fill,
      elevation: 0,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: edge, width: 3),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _LetterMark(letter: letter),
              const SizedBox(height: 8),
              Text(
                board.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2A241C),
                  height: 1.05,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// White letters with a black outline, on the letter-board blue.
class _LetterMark extends StatelessWidget {
  final String letter;

  const _LetterMark({required this.letter});

  static const _blue = Color(0xFF3060E0);
  static const _ink = Color(0xFF1A1A1A);

  @override
  Widget build(BuildContext context) {
    final count = letter.length;
    final fontSize = count <= 1
        ? 40.0
        : count == 2
            ? 28.0
            : 20.0;
    final stroke = count <= 1 ? 6.0 : 4.0;
    final style = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w900,
      height: 1,
      letterSpacing: count > 1 ? 0.5 : 0,
    );

    return Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        color: _blue,
        shape: BoxShape.circle,
        border: Border.all(color: _ink, width: 3),
      ),
      alignment: Alignment.center,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            letter,
            style: style.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = stroke
                ..strokeJoin = StrokeJoin.round
                ..color = _ink,
            ),
          ),
          Text(letter, style: style.copyWith(color: Colors.white)),
        ],
      ),
    );
  }
}

String _initials(String name) {
  final skip = {'and', 'the', 'of', 'a', '&'};
  final letters = <String>[];
  for (final raw in name.split(RegExp(r'[^A-Za-z0-9]+'))) {
    if (raw.isEmpty) continue;
    if (skip.contains(raw.toLowerCase())) continue;
    letters.add(raw[0].toUpperCase());
  }
  if (letters.isEmpty) return '?';
  return letters.take(3).join();
}

Color _colorForBoard(String name) {
  final n = name.toLowerCase();
  if (n.contains('animal')) return const Color(0xFFB7E4C7);
  if (n.contains('body')) return const Color(0xFFFFD0C2);
  if (n.contains('cloth')) return const Color(0xFFD7C6F5);
  if (n.contains('home') || n.contains('house')) return const Color(0xFFFFE0A3);
  if (n.contains('holiday')) return const Color(0xFFFFB4C4);
  if (n.contains('feel')) return const Color(0xFFFFF1A0);
  if (n.contains('food') || n.contains('drink')) return const Color(0xFFFFC48A);
  if (n.contains('people') || n.contains('family')) {
    return const Color(0xFFF8C4D8);
  }
  if (n.contains('need') || n.contains('basic')) return const Color(0xFFB9E3F7);
  if (n.contains('phrase') || n.contains('sentence')) {
    return const Color(0xFFD5C6F7);
  }
  if (n.contains('letter')) return const Color(0xFFD5E4FF);
  if (n.contains('number')) return const Color(0xFFFFD59E);
  if (n.contains('color') || n.contains('colour')) {
    return const Color(0xFFE4F4B4);
  }
  if (n.contains('game')) return const Color(0xFF9AD7FF);
  if (n.contains('talk')) return const Color(0xFFFFE14A);
  if (n.contains('play')) return const Color(0xFFC6F0C4);
  if (n.contains('school')) return const Color(0xFFFFF3A1);

  const extras = <Color>[
    Color(0xFFC9E7FF),
    Color(0xFFFFD6E8),
    Color(0xFFD9F2C8),
    Color(0xFFFFE3C2),
    Color(0xFFE4D4FF),
    Color(0xFFCFF3EA),
  ];
  final code = n.isEmpty ? 0 : n.codeUnitAt(0);
  return extras[code % extras.length];
}
