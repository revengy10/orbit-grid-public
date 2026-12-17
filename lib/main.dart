import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'game/puzzle.dart';
import 'game/session.dart';
import 'game/store.dart';
import 'play.dart';

const sky = Color(0xFF102331);
const brass = Color(0xFFF4BE78);
const mint = Color(0xFF8DDAC9);

void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Orbit Grid',
    theme: ThemeData(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: mint,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: sky,
      appBarTheme: const AppBarTheme(backgroundColor: sky),
      useMaterial3: true,
    ),
    home: Atlas(store: LocalGameStore()),
  ),
);

class Atlas extends StatefulWidget {
  final GameStore store;
  const Atlas({super.key, required this.store});
  @override
  State<Atlas> createState() => _AtlasState();
}

class _AtlasState extends State<Atlas> {
  late Future<List<GameSession>> bank = load();
  Future<List<GameSession>> load() async {
    final puzzles = Puzzle.listFromJson(
      await rootBundle.loadString(puzzleAsset),
    );
    return Future.wait(
      puzzles.map(
        (p) async => GameSession.restore(p, await widget.store.read(p.id)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: FutureBuilder<List<GameSession>>(
            future: bank,
            builder: (context, result) {
              if (result.hasError) {
                return Center(
                  child: TextButton(
                    onPressed: () => setState(() => bank = load()),
                    child: const Text('Retry loading charts'),
                  ),
                );
              }
              final sessions = result.data;
              if (sessions == null) {
                return const Center(child: CircularProgressIndicator());
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
                children: [
                  const Text(
                    'Orbit Grid',
                    style: TextStyle(
                      fontSize: 46,
                      fontFamily: 'serif',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(
                    height: 132,
                    child: CustomPaint(painter: OrbitDiagram()),
                  ),
                  Text(
                    '${sessions.where((s) => s.solved).length} / ${sessions.length} charts complete',
                    style: const TextStyle(color: mint),
                  ),
                  for (final difficulty in Difficulty.values) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 24, bottom: 10),
                      child: Text(
                        difficulty.label,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final session in sessions.where(
                          (s) => s.puzzle.difficulty == difficulty,
                        ))
                          OutlinedButton(
                            onPressed: () async {
                              var i = sessions.indexOf(session);
                              while (mounted && i < sessions.length) {
                                final next = await Navigator.of(this.context)
                                    .push<bool>(
                                      MaterialPageRoute(
                                        builder: (_) => Play(
                                          session: sessions[i],
                                          store: widget.store,
                                          hasNext: i + 1 < sessions.length,
                                        ),
                                      ),
                                    );
                                if (next != true) break;
                                i++;
                              }
                              if (mounted) setState(() {});
                            },
                            child: Text(
                              '${session.solved ? "✓ " : ""}${session.puzzle.level}',
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

class OrbitDiagram extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final center = Offset(s.width * .50, s.height * .5);
    final line = Paint()
      ..color = const Color(0xFF426270)
      ..style = PaintingStyle.stroke;
    c.save();
    c.clipRect(Offset.zero & s);
    c.translate(center.dx, center.dy);
    for (var i = 1; i <= 4; i++) {
      final w = s.width * (.19 + i * .18), h = 16.0 + i * 20;
      c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        line,
      );
      final angle = .8 + i * 1.9;
      final point = Offset(math.cos(angle) * w / 2, math.sin(angle) * h / 2);
      c.drawCircle(point, 3.0 + i, Paint()..color = i.isOdd ? mint : brass);
    }
    c.drawCircle(Offset.zero, 10, Paint()..color = brass);
    c.restore();
  }

  @override
  bool shouldRepaint(OrbitDiagram oldDelegate) => false;
}
