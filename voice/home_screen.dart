import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/board.dart';
import '../models/app_settings.dart';
import '../services/storage_service.dart';
import '../widgets/pin_dialog.dart';
import 'board_screen.dart';
import 'parent_zone_screen.dart';
import 'settings_screen.dart';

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
                        if (_settings?.childLockEnabled == true) {
                          final ok = await _requireParentPin(
                            title: 'Change Level',
                          );
                          if (!ok) return;
                        }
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
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final board = filtered[index];
                              return _BoardChoice(
                                board: board,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => BoardScreen(board: board),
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
    final letter = _initial(board.name);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: fill,
        elevation: 0,
        borderRadius: BorderRadius.circular(26),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(26),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: edge, width: 3),
            ),
            child: Column(
              children: [
                _LetterMark(letter: letter),
                const SizedBox(height: 10),
                Text(
                  board.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF2A241C),
                    height: 1.05,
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

/// Same blue letter and black outline as the letter-board pictures.
class _LetterMark extends StatelessWidget {
  final String letter;

  const _LetterMark({required this.letter});

  static const _blue = Color(0xFF3060E0);
  static const _ink = Color(0xFF1A1A1A);

  @override
  Widget build(BuildContext context) {
    final lower = letter.toLowerCase();
    final asset = RegExp(r'^[a-z]$').hasMatch(lower)
        ? 'assets/symbols/l$lower.jpg'
        : null;

    return Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: _ink, width: 3),
      ),
      clipBehavior: Clip.antiAlias,
      child: asset == null
          ? _drawn(letter)
          : Image.asset(
              asset,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => _drawn(letter),
            ),
    );
  }

  Widget _drawn(String letter) {
    const style = TextStyle(
      fontSize: 46,
      fontWeight: FontWeight.w900,
      height: 1,
    );
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            letter,
            style: style.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 7
                ..color = _ink,
            ),
          ),
          Text(letter, style: style.copyWith(color: _blue)),
        ],
      ),
    );
  }
}

String _initial(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return '?';
  return trimmed[0].toUpperCase();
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
