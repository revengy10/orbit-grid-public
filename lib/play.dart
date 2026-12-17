import 'dart:async';
import 'package:flutter/material.dart';
import 'game/delayed_warnings.dart';
import 'game/game_clock.dart';
import 'game/puzzle.dart';
import 'game/session.dart';
import 'game/store.dart';
import 'main.dart' show brass, mint, sky;

class Play extends StatefulWidget {
  final GameSession session;
  final GameStore store;
  final bool hasNext;
  const Play({
    super.key,
    required this.session,
    required this.store,
    required this.hasNext,
  });
  @override
  State<Play> createState() => _PlayState();
}

class _PlayState extends State<Play> with WidgetsBindingObserver {
  GameSession get game => widget.session;
  late final clock = GameClock(game.seconds);
  late final warnings = DelayedWarnings(
    onChanged: () {
      if (mounted) setState(() {});
    },
  );
  late Timer timer;
  bool saveError = false, modal = false;
  void check() =>
      warnings.update(PuzzleRules.conflicts(game.puzzle, game.board));
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    check();
    if (!game.solved) clock.start();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (clock.isRunning) {
        setState(() => game.seconds = clock.seconds);
        if (game.seconds % 5 == 0) save();
      }
    });
  }

  Future<void> save() async {
    try {
      await widget.store.write(game.puzzle.id, game.toJson());
      if (mounted && saveError) setState(() => saveError = false);
    } catch (_) {
      if (mounted && !saveError) setState(() => saveError = true);
    }
  }

  void stop() {
    clock.stop();
    game.seconds = clock.seconds;
    save();
  }

  void resume() {
    if (!game.solved && !modal) clock.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      resume();
    } else {
      stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer.cancel();
    warnings.dispose();
    stop();
    super.dispose();
  }

  void change(VoidCallback action) {
    setState(() {
      action();
      check();
      if (game.solved) clock.stop();
    });
    save();
  }

  Future<void> dialog({
    required String title,
    required String message,
    VoidCallback? confirm,
  }) async {
    modal = true;
    stop();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          if (confirm != null)
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirm == null ? 'Continue' : 'Reset'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (ok == true) confirm?.call();
    modal = false;
    resume();
  }

  @override
  Widget build(BuildContext context) {
    final p = game.puzzle;
    return Scaffold(
      appBar: AppBar(
        title: Text('Chart ${p.level}'),
        actions: [
          IconButton(
            tooltip: 'Rules',
            icon: const Icon(Icons.help_outline),
            onPressed: () => dialog(
              title: 'How to play',
              message:
                  'Tap a cell to cycle through star, orbit, and empty. Each row and column needs equal amounts of both symbols. Three identical neighbors in a line break the rule. An = connects matching symbols, and × connects opposites. Dotted cells are starting clues.',
            ),
          ),
          IconButton(
            tooltip: 'Pause',
            icon: const Icon(Icons.pause),
            onPressed: () =>
                dialog(title: 'Paused', message: 'Your chart is saved.'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${p.difficulty.label} · ${p.size} × ${p.size}'),
                    Text(
                      '${game.seconds ~/ 60}:${(game.seconds % 60).toString().padLeft(2, "0")}',
                      style: const TextStyle(color: mint),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                AspectRatio(
                  aspectRatio: 1,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final step = box.maxWidth / p.size;
                      final conflicts = PuzzleRules.conflicts(p, game.board);
                      return Stack(
                        children: [
                          for (var i = 0; i < p.cells; i++)
                            Positioned(
                              left: (i % p.size) * step,
                              top: (i ~/ p.size) * step,
                              width: step,
                              height: step,
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: Semantics(
                                  label:
                                      '${p.describe(i)}, ${symbols[game.board[i]]}',
                                  button: !p.isGiven(i),
                                  child: Material(
                                    color:
                                        conflicts.contains(i) &&
                                            warnings.visible.contains(i)
                                        ? const Color(0xFF844C50)
                                        : p.isGiven(i)
                                        ? const Color(0xFF2F4655)
                                        : const Color(0xFF203644),
                                    borderRadius: BorderRadius.circular(8),
                                    child: InkWell(
                                      onTap: p.isGiven(i) || game.solved
                                          ? null
                                          : () => change(() => game.tap(i)),
                                      onLongPress: p.isGiven(i) || game.solved
                                          ? null
                                          : () => change(() => game.clear(i)),
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          if (game.board[i] != 0)
                                            Icon(
                                              game.board[i] == 1
                                                  ? Icons.star_rounded
                                                  : Icons
                                                        .radio_button_unchecked,
                                              size: step * .53,
                                              color: game.board[i] == 1
                                                  ? brass
                                                  : mint,
                                            ),
                                          if (p.isGiven(i))
                                            const Positioned(
                                              bottom: 5,
                                              right: 5,
                                              child: Icon(
                                                Icons.circle,
                                                size: 3,
                                                color: Colors.white70,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          for (final e in p.relations)
                            Positioned(
                              left:
                                  ((e.a % p.size + e.b % p.size + 1) / 2) *
                                      step -
                                  8,
                              top:
                                  ((e.a ~/ p.size + e.b ~/ p.size + 1) / 2) *
                                      step -
                                  8,
                              width: 16,
                              height: 16,
                              child: IgnorePointer(
                                child: ColoredBox(
                                  color: sky,
                                  child: Center(
                                    child: Text(
                                      e.same ? '=' : '×',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        height: 1,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                if (game.solved) ...[
                  const Text(
                    'Chart complete',
                    style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 30,
                      color: brass,
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, widget.hasNext),
                    child: Text(
                      widget.hasNext ? 'Next chart' : 'Back to atlas',
                    ),
                  ),
                ] else
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: game.history.isEmpty
                            ? null
                            : () => change(game.undo),
                        icon: const Icon(Icons.undo),
                        label: const Text('Undo'),
                      ),
                      TextButton.icon(
                        onPressed: game.hintsLeft == 0
                            ? null
                            : () => change(game.hint),
                        icon: const Icon(Icons.lightbulb_outline),
                        label: Text('Hint (${game.hintsLeft})'),
                      ),
                      IconButton(
                        tooltip: 'Reset chart',
                        icon: const Icon(Icons.restart_alt),
                        onPressed: () => dialog(
                          title: 'Reset chart?',
                          message: 'Clear the moves and timer for this chart?',
                          confirm: () => change(() {
                            game.reset();
                            clock.reset();
                          }),
                        ),
                      ),
                    ],
                  ),
                if (game.message != null) Text(game.message!),
                if (saveError)
                  TextButton(
                    onPressed: save,
                    child: const Text('Save failed · Retry'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
