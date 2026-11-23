/// Source of the current time. Inject it instead of calling `DateTime.now()`
/// so tests can freeze time (reminders, Leitner schedules, "3 days old").
abstract class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// A clock fixed at a given time; tests can move it forward.
class FixedClock implements Clock {
  FixedClock(this._now);

  DateTime _now;

  @override
  DateTime now() => _now;

  void set(DateTime value) => _now = value;

  void advance(Duration by) => _now = _now.add(by);
}
