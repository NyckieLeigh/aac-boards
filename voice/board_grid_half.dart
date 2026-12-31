import 'package:flutter/material.dart';
import '../models/word_item.dart';
import 'word_button.dart';

class BoardGrid extends StatelessWidget {
  final List<WordItem> words;
  final void Function(WordItem) onWordTap;
  final void Function(WordItem)? onWordLongPress;
  final double sizeMultiplier;

  const BoardGrid({
    super.key,
    required this.words,
    required this.onWordTap,
    this.onWordLongPress,
    this.sizeMultiplier = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    // Sort by order
    final sorted = List<WordItem>.from(words)
      ..sort((a, b) => a.order.compareTo(b.order));

    return GridView.builder(
      padding: const EdgeInsets.all(10),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _getCrossAxisCount(context),
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 0.85,
      ),
      itemCount: sorted.length,
      itemBuilder: (context, index) {
        final word = sorted[index];
        return WordButton(
          word: word,
          sizeMultiplier: sizeMultiplier,
          onTap: () => onWordTap(word),
          onLongPress:
              onWordLongPress != null ? () => onWordLongPress!(word) : null,
        );
      },
    );
  }

  int _getCrossAxisCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width > 900) return 10;
    if (width > 600) return 8;
    return 6;
  }
}