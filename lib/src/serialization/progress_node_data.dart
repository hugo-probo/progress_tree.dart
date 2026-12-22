import '../values/node_id.dart';
import '../values/progress.dart';
import '../enums/progress_mode.dart';

sealed class ProgressNodeData<T> {
  final NodeId id;
  final NodeId? parentId;
  final String? label;
  final double weight;

  const ProgressNodeData({
    required this.id,
    required this.parentId,
    required this.label,
    required this.weight,
  });
}

final class ProgressBranchData<T> extends ProgressNodeData<T> {
  final ProgressMode mode;

  const ProgressBranchData({
    required super.id,
    required super.parentId,
    required super.label,
    required super.weight,
    required this.mode,
  });
}

final class ProgressLeafData<T> extends ProgressNodeData<T> {
  final T value;
  final Progress progress;

  const ProgressLeafData({
    required super.id,
    required super.parentId,
    required super.label,
    required super.weight,
    required this.value,
    required this.progress,
  });
}
