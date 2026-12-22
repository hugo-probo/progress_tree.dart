import '../values/node_id.dart';
import '../values/progress.dart';
import '../enums/progress_availability.dart';
import '../enums/progress_mode.dart';

/// Represents a read-only view of a node in the progress tree.
sealed class ProgressNodeView<T> {
  final NodeId id;
  final NodeId? parentId;
  final String? label;
  final double weight;
  final Progress progress;
  final bool isComplete;
  final ProgressAvailability availability;

  const ProgressNodeView({
    required this.id,
    required this.parentId,
    required this.label,
    required this.weight,
    required this.progress,
    required this.isComplete,
    required this.availability,
  });
}

/// Represents a read-only view of a branch.
final class ProgressBranchView<T> extends ProgressNodeView<T> {
  final ProgressMode mode;
  final List<NodeId> childrenIds;

  const ProgressBranchView({
    required super.id,
    required super.parentId,
    required super.label,
    required super.weight,
    required super.progress,
    required super.isComplete,
    required super.availability,
    required this.mode,
    required this.childrenIds,
  });
}

/// Represents a read-only view of a leaf.
final class ProgressLeafView<T> extends ProgressNodeView<T> {
  final T value;

  const ProgressLeafView({
    required super.id,
    required super.parentId,
    required super.label,
    required super.weight,
    required super.progress,
    required super.isComplete,
    required super.availability,
    required this.value,
  });
}
