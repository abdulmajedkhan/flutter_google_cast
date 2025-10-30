/// Utility helpers for generating deterministic alarm identifiers.
///
/// The previous implementation relied on the default `Object.hashCode`, which
/// is intentionally not guaranteed to be stable between application launches
/// and has a non-trivial risk of collisions.  Alarm identifiers that collide
/// can cause alarms from one routine to unexpectedly override or cancel
/// another routine.
///
/// This generator implements a simple variant of the 32-bit FNV-1a hashing
/// algorithm.  The algorithm is deterministic across platforms, fast, and has
/// excellent distribution characteristics for short string inputs such as
/// routine identifiers and weekday keys.  We also guarantee that the resulting
/// value fits inside the positive 32-bit signed integer range so it can be used
/// safely with platform alarm schedulers that expect a non-negative `int`.
class AlarmIdGenerator {
  const AlarmIdGenerator._();

  /// Generates a deterministic alarm identifier for an entire routine.
  ///
  /// The generated identifier is stable across application launches for the
  /// same [routineId].
  static int generateForRoutine(String routineId) =>
      _generate('routine::$routineId');

  /// Generates a deterministic alarm identifier for a routine on a specific
  /// day of the week.
  ///
  /// Using dedicated identifiers per day ensures that daily alarms can be
  /// updated or cancelled independently without affecting other days of the
  /// same routine.
  static int generateForDailyRoutine(String routineId, String dayKey) =>
      _generate('routine::$routineId::day::$dayKey');

  // Implementation based on 32-bit FNV-1a hash.
  static int _generate(String seed) {
    const int fnvPrime = 0x01000193;
    const int fnvOffset = 0x811C9DC5;

    var hash = fnvOffset;
    for (final codeUnit in seed.codeUnits) {
      hash ^= codeUnit & 0xFF;
      hash = (hash * fnvPrime) & 0x7fffffff; // force 31-bit positive range.
    }

    if (hash == 0) {
      // Zero is technically a valid alarm identifier, but treating it as
      // special helps catch accidental misuse where an empty seed was passed.
      // Fallback to a fixed non-zero value.
      return fnvPrime;
    }

    return hash;
  }
}
