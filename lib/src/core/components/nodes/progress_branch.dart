part of '../../progress_tree.dart';

final class _ProgressBranch<T> extends _ProgressNode<T> {
  ProgressMode mode;
  final List<NodeId> childrenIds;

  Progress aggregateProgress;

  _ProgressBranch({
    required super.id,
    required super.parentId,
    required super.label,
    required super.weight,
    required this.mode,
    List<NodeId> childrenIds = const [],
    this.aggregateProgress = Progress.zero,
  }) : childrenIds = List.of(childrenIds);

  @override
  Progress get progress => aggregateProgress;
}
