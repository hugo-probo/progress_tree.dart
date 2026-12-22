/// Represents a normalized progress value between 0.0 and 1.0.
final class Progress {
  final double value;

  const Progress._(this.value);

  factory Progress(double value) {
    if (!value.isFinite || value < 0.0 || value > 1.0) {
      throw ArgumentError.value(
        value,
        'value',
        'Progress must be between 0.0 and 1.0.',
      );
    }

    return Progress._(value);
  }

  static const zero = Progress._(0.0);
  static const complete = Progress._(1.0);

  bool get isZero => value == 0.0;

  bool get isComplete => value == 1.0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Progress && value == other.value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'Progress($value)';
}
