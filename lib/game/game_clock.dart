class GameClock {
  GameClock(this.saved);
  int saved;
  final elapsed = Stopwatch();
  int get seconds => saved + elapsed.elapsed.inSeconds;
  bool get isRunning => elapsed.isRunning;
  void start() => elapsed.start();
  void stop() => elapsed.stop();
  void reset() {
    saved = 0;
    elapsed.reset();
  }
}
