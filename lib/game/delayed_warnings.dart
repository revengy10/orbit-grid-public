import 'dart:async';

class DelayedWarnings {
  DelayedWarnings({required this.onChanged});
  final void Function() onChanged;
  final visible = <int>{};
  final timers = <int, Timer>{};
  void update(Set<int> cells) {
    visible.retainAll(cells);
    for (final i in timers.keys.toList()) {
      if (!cells.contains(i)) timers.remove(i)?.cancel();
    }
    for (final i in cells) {
      if (!visible.contains(i)) {
        timers.putIfAbsent(
          i,
          () => Timer(const Duration(milliseconds: 1200), () {
            timers.remove(i);
            visible.add(i);
            onChanged();
          }),
        );
      }
    }
  }

  void dispose() {
    for (final timer in timers.values) {
      timer.cancel();
    }
    timers.clear();
  }
}
