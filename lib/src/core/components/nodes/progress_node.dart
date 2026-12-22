part of '../../progress_tree.dart';

sealed class _ProgressNode<T> {
  final NodeId id;
  NodeId? parentId;

  String? label;
  double weight;

  _ProgressNode({
    required this.id,
    required this.parentId,
    required this.label,
    required this.weight,
  });

  Progress get progress;
}
