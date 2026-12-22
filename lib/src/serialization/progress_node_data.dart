import '../values/node_id.dart';
import '../values/progress.dart';
import '../enums/progress_mode.dart';

/// Base class containing the data shared by all progress tree nodes.
sealed class ProgressNodeData<T> {
  final NodeId id;
  final NodeId? parentId;
  final String? label;
  final double weight;

  const ProgressNodeData({
    required this.id,
    required this.parentId,
    this.label,
    required this.weight,
  });
}

/// Stores the data and configuration of a branch in a progress tree.
///
/// A branch organizes child nodes and defines how their progress
/// is aggregated.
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

/// Stores the data and progress value of a leaf in a progress tree.
///
/// A leaf represents an individual item and holds its associated value.
final class ProgressLeafData<T> extends ProgressNodeData<T> {
  final T value;
  final Progress progress;

  const ProgressLeafData({
    required super.id,
    required super.parentId,
    super.label,
    required super.weight,
    required this.value,
    required this.progress,
  });
}
