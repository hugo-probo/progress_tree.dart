import '../values/node_id.dart';

/// Base exception for errors encountered while managing a progress tree.
sealed class ProgressTreeException implements Exception {
  final String message;

  const ProgressTreeException(this.message);

  @override
  String toString() => message;
}

/// Indicates that the requested node does not exist in the tree.
final class NodeNotFoundException extends ProgressTreeException {
  final NodeId nodeId;

  NodeNotFoundException(this.nodeId) : super('Node not found: $nodeId');
}

/// Indicates that an operation is invalid for the specified node.
final class InvalidNodeOperationException extends ProgressTreeException {
  const InvalidNodeOperationException(super.message);
}

/// Indicates that the progress tree contains an invalid structure or configuration.
final class InvalidProgressTreeException extends ProgressTreeException {
  const InvalidProgressTreeException(super.message);
}
