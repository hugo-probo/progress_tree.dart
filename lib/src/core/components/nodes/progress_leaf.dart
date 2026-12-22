part of '../../progress_tree.dart';

final class _ProgressLeaf<T> extends _ProgressNode<T> {
  T value;

  @override
  Progress progress;

  _ProgressLeaf({
    required super.id,
    required super.parentId,
    required super.label,
    required super.weight,
    required this.value,
    this.progress = Progress.zero,
  });
}
