import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// A parent's saved voice for one button.
class VoiceClipChoice {
  final String? path;
  final bool removed;

  const VoiceClipChoice.saved(this.path) : removed = false;
  const VoiceClipChoice.removed()
      : path = null,
        removed = true;
}

/// Plays and stores voice clips. Recording itself happens in [VoiceClipSheet].
class VoiceClipService {
  final AudioPlayer _player = AudioPlayer();

  Future<void> stop() async {
    try {
      await _player.stop();
    } catch (_) {}
  }

  /// Plays a saved clip. Returns false when there is nothing to play.
  Future<bool> play(String? path) async {
    if (path == null || path.isEmpty) return false;
    final file = File(path);
    if (!await file.exists()) return false;
    try {
      await _player.stop();
      await _player.play(DeviceFileSource(path));
      return true;
    } catch (e) {
      debugPrint('Voice clip play error: $e');
      return false;
    }
  }

  Future<String> pathFor(String wordId) async {
    final directory = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(directory.path, 'voice_clips'));
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    return p.join(folder.path, '$wordId.m4a');
  }

  Future<void> deleteClip(String? path) async {
    if (path == null || path.isEmpty) return;
    final file = File(path);
    if (await file.exists()) {
      try {
        await file.delete();
      } catch (e) {
        debugPrint('Voice clip delete error: $e');
      }
    }
  }

  void dispose() {
    _player.dispose();
  }
}

/// Parent screen for recording a voice onto one button.
class VoiceClipSheet extends StatefulWidget {
  final String label;
  final String? existingPath;
  final String wordId;
  final VoiceClipService voice;

  const VoiceClipSheet({
    super.key,
    required this.label,
    required this.existingPath,
    required this.wordId,
    required this.voice,
  });

  static Future<VoiceClipChoice?> show(
    BuildContext context, {
    required String label,
    required String? existingPath,
    required String wordId,
    required VoiceClipService voice,
  }) {
    return showModalBottomSheet<VoiceClipChoice>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => VoiceClipSheet(
        label: label,
        existingPath: existingPath,
        wordId: wordId,
        voice: voice,
      ),
    );
  }

  @override
  State<VoiceClipSheet> createState() => _VoiceClipSheetState();
}

class _VoiceClipSheetState extends State<VoiceClipSheet> {
  final AudioRecorder _recorder = AudioRecorder();
  bool _recording = false;
  bool _busy = false;
  String? _draftPath;
  late String? _savedPath;

  bool get _hasSaved => _savedPath != null && _savedPath!.isNotEmpty;
  bool get _hasDraft => _draftPath != null;

  @override
  void initState() {
    super.initState();
    _savedPath = widget.existingPath;
  }

  @override
  void dispose() {
    if (_recording) {
      _recorder.stop();
    }
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _toggleRecord() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (_recording) {
        final path = await _recorder.stop();
        if (!mounted) return;
        setState(() {
          _recording = false;
          _draftPath = path;
        });
        return;
      }

      final allowed = await _recorder.hasPermission();
      if (!allowed) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Allow the microphone so you can record your voice.'),
            ),
          );
        }
        return;
      }

      await widget.voice.stop();
      final directory = await getApplicationDocumentsDirectory();
      final folder = Directory(p.join(directory.path, 'voice_clips'));
      if (!await folder.exists()) {
        await folder.create(recursive: true);
      }
      final draft = p.join(folder.path, '${widget.wordId}_draft.m4a');
      final old = File(draft);
      if (await old.exists()) await old.delete();

      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: draft,
      );
      if (!mounted) return;
      setState(() {
        _recording = true;
        _draftPath = null;
      });
    } catch (e) {
      debugPrint('Record error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recording did not start. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _play() async {
    final path = _draftPath ?? _savedPath;
    await widget.voice.play(path);
  }

  Future<void> _useThis() async {
    final draft = _draftPath;
    if (draft == null) return;
    final dest = await widget.voice.pathFor(widget.wordId);
    try {
      if (await File(dest).exists()) await File(dest).delete();
      await File(draft).copy(dest);
      await File(draft).delete();
    } catch (e) {
      debugPrint('Save voice error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save that recording.')),
        );
      }
      return;
    }
    if (mounted) Navigator.pop(context, VoiceClipChoice.saved(dest));
  }

  Future<void> _remove() async {
    await widget.voice.deleteClip(_savedPath);
    final draft = _draftPath;
    if (draft != null) {
      final file = File(draft);
      if (await file.exists()) await file.delete();
    }
    if (mounted) Navigator.pop(context, const VoiceClipChoice.removed());
  }

  @override
  Widget build(BuildContext context) {
    final status = _recording
        ? 'Recording… tap Stop when you are done.'
        : _hasDraft
            ? 'Listen, then save it on this button.'
            : _hasSaved
                ? 'Your voice is on this button.'
                : 'The computer voice is used until you record.';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(status, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _busy ? null : _toggleRecord,
              icon: Icon(_recording ? Icons.stop : Icons.mic),
              label: Text(_recording ? 'Stop' : 'Record'),
              style: FilledButton.styleFrom(
                backgroundColor: _recording ? Colors.red.shade700 : null,
                padding: const EdgeInsets.symmetric(vertical: 16),
                textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: (_recording || (!_hasDraft && !_hasSaved)) ? null : _play,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Play'),
            ),
            if (_hasDraft) ...[
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _recording ? null : _useThis,
                child: const Text('Save on this button'),
              ),
            ],
            if (_hasSaved) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _recording ? null : _remove,
                child: const Text('Remove your voice'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
