import '../values/node_id.dart';

sealed class ProgressTreeException implements Exception {
  final String message;

  const ProgressTreeException(this.message);

  @override
  String toString() => message;
}

final class NodeNotFoundException extends ProgressTreeException {
  final NodeId nodeId;

  NodeNotFoundException(this.nodeId) : super('Node not found: $nodeId');
}

final class InvalidNodeOperationException extends ProgressTreeException {
  const InvalidNodeOperationException(super.message);
}

final class InvalidProgressTreeException extends ProgressTreeException {
  const InvalidProgressTreeException(super.message);
}
