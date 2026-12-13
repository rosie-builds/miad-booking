/// Injectable clock so the availability rules can be tested against a fixed
/// "now" instead of the wall clock.
class Clock {
  const Clock();

  DateTime now() => DateTime.now();
}

class FixedClock extends Clock {
  const FixedClock(this.fixed);

  final DateTime fixed;

  @override
  DateTime now() => fixed;
}
