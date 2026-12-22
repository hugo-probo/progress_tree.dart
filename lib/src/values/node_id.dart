import 'package:uuid/uuid.dart';

/// A unique identifier for a node in a progress tree.
final class NodeId {
  static final Uuid _uuid = Uuid();

  final String value;

  NodeId(String value) : value = value {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, 'value', 'Cannot be empty');
    }
  }

  factory NodeId.generate() {
    return NodeId(_uuid.v4());
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is NodeId && value == other.value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}
