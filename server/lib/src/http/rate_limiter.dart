/// Counts attempts per key (e.g. "login:<ip>:<email>") in a sliding time
/// window. Kept in memory: fine for ONE server instance (the pilot). With
/// several instances you'd keep the counts in a shared store like Redis.
class RateLimiter {
  RateLimiter({required this.max, required this.window, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final int max;
  final Duration window;
  final DateTime Function() _clock;
  final _hits = <String, List<DateTime>>{};

  /// Records an attempt. Returns how long to wait if over the limit,
  /// or null when the attempt is allowed.
  Duration? hit(String key) {
    final now = _clock();
    final recent = (_hits[key] ?? const <DateTime>[])
        .where((t) => now.difference(t) < window)
        .toList();
    if (recent.length >= max) {
      _hits[key] = recent;
      return window - now.difference(recent.first);
    }
    _hits[key] = recent..add(now);
    if (_hits.length > 10000) {
      _hits.removeWhere((_, v) => v.every((t) => now.difference(t) >= window));
    }
    return null;
  }

  void reset(String key) => _hits.remove(key);
}
