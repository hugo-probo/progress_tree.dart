import 'package:progress_tree/src/values/node_id.dart';
import 'package:progress_tree/src/values/progress.dart';
import 'package:progress_tree/src/enums/progress_availability.dart';
import 'package:progress_tree/src/enums/progress_mode.dart';
import 'package:progress_tree/src/dto/progress_node_data.dart';
import 'package:progress_tree/src/snapshots/progress_node_view.dart';
import 'package:progress_tree/src/exceptions/progress_tree_exception.dart';

part 'components/nodes/progress_node.dart';
part 'components/nodes/progress_branch.dart';
part 'components/nodes/progress_leaf.dart';

/// A hierarchical tree for managing and calculating progress.
///
/// A progress tree consists of branches and leaves.
/// Branches organize nodes and define how their progress is aggregated.
/// Leaves hold values and individual progress.
///
/// Supports sequential and parallel progress modes.
class ProgressTree<T> {
  final Map<NodeId, _ProgressNode<T>> _nodes;
  final NodeId rootId;

  /// Creates a new empty progress tree.
  ///
  /// The tree starts with a root branch.
  ProgressTree({
    String? rootLabel,
    ProgressMode rootMode = ProgressMode.parallel,
  }) : rootId = NodeId.generate(),
       _nodes = {} {
    _nodes[rootId] = _ProgressBranch<T>(
      id: rootId,
      parentId: null,
      label: rootLabel,
      weight: 1.0,
      mode: rootMode,
    );
  }

  ProgressTree._({required this._nodes, required this.rootId});

  /// Creates an independent copy of this progress tree.
  ///
  /// Node instances and child lists are copied, but leaf values of type [T]
  /// retain their original references (shallow copy).
  ProgressTree<T> clone() {
    final clonedNodes = <NodeId, _ProgressNode<T>>{};

    for (final entry in _nodes.entries) {
      final node = entry.value;

      clonedNodes[entry.key] = switch (node) {
        _ProgressBranch<T>() => _ProgressBranch<T>(
          id: node.id,
          parentId: node.parentId,
          label: node.label,
          weight: node.weight,
          mode: node.mode,
          childrenIds: node.childrenIds,
          aggregateProgress: node.aggregateProgress,
        ),
        _ProgressLeaf<T>() => _ProgressLeaf<T>(
          id: node.id,
          parentId: node.parentId,
          label: node.label,
          weight: node.weight,
          value: node.value,
          progress: node.progress,
        ),
      };
    }

    return ProgressTree<T>._(nodes: clonedNodes, rootId: rootId);
  }

  /// Creates a progress tree from an existing collection of nodes.
  ///
  /// Validates the supplied nodes and their hierarchical relationships.
  factory ProgressTree.fromNodes({required List<ProgressNodeData<T>> nodes}) {
    if (nodes.isEmpty) {
      throw const InvalidProgressTreeException(
        'Progress tree cannot be empty.',
      );
    }

    final nodeMap = <NodeId, _ProgressNode<T>>{};

    // 1. Create internal nodes.
    for (final data in nodes) {
      if (nodeMap.containsKey(data.id)) {
        throw InvalidProgressTreeException('Duplicate node ID: ${data.id}');
      }

      if (!data.weight.isFinite || data.weight < 0) {
        throw InvalidProgressTreeException(
          'Invalid weight for node: ${data.id}',
        );
      }

      if (data is ProgressBranchData<T>) {
        nodeMap[data.id] = _ProgressBranch<T>(
          id: data.id,
          parentId: data.parentId,
          label: data.label,
          weight: data.weight,
          mode: data.mode,
        );
      } else if (data is ProgressLeafData<T>) {
        nodeMap[data.id] = _ProgressLeaf<T>(
          id: data.id,
          parentId: data.parentId,
          label: data.label,
          weight: data.weight,
          value: data.value,
          progress: data.progress,
        );
      }
    }

    // 2. Identify the root.
    final roots = nodeMap.values
        .where((node) => node.parentId == null)
        .toList();

    if (roots.length != 1 || roots.first is! _ProgressBranch<T>) {
      throw const InvalidProgressTreeException(
        'Progress tree must have exactly one branch root.',
      );
    }

    final root = roots.first;

    // 3. Reconstruct parent-child relationships.
    for (final node in nodeMap.values) {
      if (node.id == root.id) continue;

      if (node.parentId == node.id) {
        throw InvalidProgressTreeException(
          'A node cannot be its own parent: ${node.id}',
        );
      }

      final parent = nodeMap[node.parentId];

      if (parent == null) {
        throw InvalidProgressTreeException(
          'Parent not found for node: ${node.id}',
        );
      }

      if (parent is! _ProgressBranch<T>) {
        throw InvalidProgressTreeException(
          'Parent must be a branch: ${node.parentId}',
        );
      }

      parent.childrenIds.add(node.id);
    }

    // 4. Validate that every node is reachable from the root.
    final visited = <NodeId>{};
    final pending = <NodeId>[root.id];

    while (pending.isNotEmpty) {
      final currentId = pending.removeLast();

      if (!visited.add(currentId)) {
        throw InvalidProgressTreeException(
          'Circular relationship detected at node: $currentId',
        );
      }

      final current = nodeMap[currentId];

      if (current is _ProgressBranch<T>) {
        pending.addAll(current.childrenIds);
      }
    }

    if (visited.length != nodeMap.length) {
      throw InvalidProgressTreeException(
        'Tree contains nodes that are not reachable from the root.',
      );
    }

    // 5. Create tree and recalculate aggregate progress.
    final tree = ProgressTree<T>._(nodes: nodeMap, rootId: root.id);

    tree._recalculateAllProgress();

    return tree;
  }

  /// Converts the progress tree into a flat collection of node data.
  ///
  /// Nodes are traversed in depth-first order, starting from the root.
  /// The resulting data preserves node IDs, parent IDs, labels, weights,
  /// branch modes, leaf values, and leaf progress.
  List<ProgressNodeData<T>> toNodes() {
    final result = <ProgressNodeData<T>>[];

    void visit(_ProgressNode<T> node) {
      switch (node) {
        case _ProgressBranch<T>():
          result.add(
            ProgressBranchData<T>(
              id: node.id,
              parentId: node.parentId,
              label: node.label,
              weight: node.weight,
              mode: node.mode,
            ),
          );

          for (final childId in node.childrenIds) {
            visit(_nodes[childId]!);
          }

        case _ProgressLeaf<T>():
          result.add(
            ProgressLeafData<T>(
              id: node.id,
              parentId: node.parentId,
              label: node.label,
              weight: node.weight,
              value: node.value,
              progress: node.progress,
            ),
          );
      }
    }

    visit(_nodes[rootId]!);

    return List.unmodifiable(result);
  }

  /* PROPERTIES */

  Progress get overallProgress =>
      (_nodes[rootId] as _ProgressBranch<T>).aggregateProgress;

  bool get isComplete => _isNodeComplete(_nodes[rootId]!);

  int get nodeCount => _nodes.length;

  int get branchCount => _nodes.values.whereType<_ProgressBranch<T>>().length;

  int get leafCount => _nodes.values.whereType<_ProgressLeaf<T>>().length;

  /* ADDING NODES */

  /// Adds a new branch to the tree.
  ///
  /// A branch can contain other branches and leaves.
  NodeId addBranch({
    required NodeId parentId,
    String? label,
    double weight = 1.0,
    ProgressMode mode = ProgressMode.parallel,
    NodeId? id,
  }) {
    final parent = _getBranch(parentId);
    _validateWeight(weight);

    final nodeId = id ?? NodeId.generate();

    if (_nodes.containsKey(nodeId)) {
      throw InvalidNodeOperationException('Node ID already exists: $nodeId');
    }

    final branch = _ProgressBranch<T>(
      id: nodeId,
      parentId: parentId,
      label: label,
      weight: weight,
      mode: mode,
    );

    _nodes[nodeId] = branch;
    parent.childrenIds.add(nodeId);

    _recalculateAncestors(parentId);

    return nodeId;
  }

  /// Adds a new leaf to the tree.
  ///
  /// A leaf represents an individual item that holds a value and progress.
  NodeId addLeaf({
    required NodeId parentId,
    required T value,
    String? label,
    double weight = 1.0,
    Progress progress = Progress.zero,
    NodeId? id,
  }) {
    final parent = _getBranch(parentId);
    _validateWeight(weight);

    final nodeId = id ?? NodeId.generate();

    if (_nodes.containsKey(nodeId)) {
      throw InvalidNodeOperationException('Node ID already exists: $nodeId');
    }

    final leaf = _ProgressLeaf<T>(
      id: nodeId,
      parentId: parentId,
      label: label,
      weight: weight,
      value: value,
      progress: progress,
    );

    _nodes[nodeId] = leaf;
    parent.childrenIds.add(nodeId);

    _recalculateAncestors(parentId);

    return nodeId;
  }

  /* UPDATING NODES */

  /// Updates the progress of a leaf.
  ///
  /// Progress must be within the range of 0.0 to 1.0.
  void updateProgress(NodeId id, Progress progress) {
    final node = _nodes[id];

    if (node == null) {
      throw NodeNotFoundException(id);
    }

    if (node is! _ProgressLeaf<T>) {
      throw InvalidNodeOperationException(
        'Cannot manually update branch progress.',
      );
    }

    node.progress = progress;

    _recalculateAncestors(node.parentId);
  }

  /// Completes all descendant leaves of the specified node.
  ///
  /// If [id] identifies a leaf, completes that leaf.
  /// If [id] identifies a branch, completes all descendant leaves.
  ///
  /// Branch progress is recalculated from its children.
  void completeSubtree(NodeId id) {
    if (!_nodes.containsKey(id)) {
      throw NodeNotFoundException(id);
    }
    _completeSubtreeRecursive(id);
    _recalculateAncestors(id);
  }

  /// Updates the weight of a node.
  ///
  /// Weight determines the node's contribution to its parent's aggregate progress.
  void updateWeight(NodeId id, double weight) {
    _validateWeight(weight);

    final node = _nodes[id];

    if (node == null) {
      throw NodeNotFoundException(id);
    }

    node.weight = weight;

    _recalculateAncestors(node.parentId);
  }

  /// Changes the progress aggregation mode of a branch.
  ///
  /// Sequential branches require children to progress in order,
  /// while parallel branches allow children to progress independently.
  void updateMode(NodeId id, ProgressMode mode) {
    final node = _nodes[id];

    if (node == null) {
      throw NodeNotFoundException(id);
    }

    if (node is! _ProgressBranch<T>) {
      throw InvalidNodeOperationException('Cannot update mode of a leaf node.');
    }

    node.mode = mode;
  }

  /// Updates the label of a node.
  void updateLabel(NodeId id, {required String? label}) {
    final node = _nodes[id];

    if (node == null) {
      throw NodeNotFoundException(id);
    }

    node.label = label;
  }

  /// Updates the value associated with a leaf.
  void updateValue(NodeId id, T value) {
    final node = _nodes[id];

    if (node == null) {
      throw NodeNotFoundException(id);
    }

    if (node is! _ProgressLeaf<T>) {
      throw InvalidNodeOperationException(
        'Cannot update value of a branch node.',
      );
    }

    node.value = value;
  }

  /* REMOVING AND RESETTING */

  /// Removes a node and its descendants from the tree.
  void remove(NodeId id) {
    final node = _nodes[id];

    if (node == null) {
      throw NodeNotFoundException(id);
    }

    if (id == rootId) {
      throw InvalidNodeOperationException('Cannot remove the root node.');
    }

    final parent = _getBranch(node.parentId!);

    _removeSubtree(id);

    parent.childrenIds.remove(id);

    _recalculateAncestors(parent.id);
  }

  /// Removes all nodes (except root) from the tree and restores its initial structure.
  void clear() {
    final root = _nodes[rootId] as _ProgressBranch<T>;

    for (final childId in List<NodeId>.of(root.childrenIds)) {
      _removeSubtree(childId);
    }

    root.childrenIds.clear();
    root.aggregateProgress = Progress.zero;
  }

  /// Resets the progress of a node and its descendants.
  void resetProgress() {
    _resetBranch(_nodes[rootId] as _ProgressBranch<T>);
  }

  /* MOVING NODES */

  /// Moves a node before another node within the same parent branch.
  ///
  /// The target node determines the new position.
  void moveBefore(NodeId id, NodeId targetId) {
    _validateTargetIsNotRoot(targetId);
    _validateMove(id, targetId);

    final target = _nodes[targetId]!;
    final targetParent = _getBranch(target.parentId!);

    _moveToPosition(id, targetParent, targetId, after: false);
  }

  /// Moves a node after another node within the same parent branch.
  ///
  /// The target node determines the new position.
  void moveAfter(NodeId id, NodeId targetId) {
    _validateTargetIsNotRoot(targetId);
    _validateMove(id, targetId);

    final target = _nodes[targetId]!;
    final targetParent = _getBranch(target.parentId!);

    _moveToPosition(id, targetParent, targetId, after: true);
  }

  /// Moves a node inside another branch.
  ///
  /// The target branch becomes the node's new parent.
  void moveInside(NodeId id, NodeId parentId) {
    _validateMove(id, parentId);

    final destination = _getBranch(parentId);

    _moveToPosition(id, destination, null);
  }

  /* QUERYING NODES */

  /// Checks whether the tree contains a node with the given identifier.
  bool containsNode(NodeId id) {
    return _nodes.containsKey(id);
  }

  /// Returns the root node of the tree.
  ProgressNodeView<T> getRoot() {
    return _toNodeView(_nodes[rootId]!);
  }

  /// Returns the node with the given identifier.
  ///
  /// Throws [NodeNotFoundException] if the node does not exist.
  ProgressNodeView<T> getNode(NodeId id) {
    final node = _nodes[id];

    if (node == null) {
      throw NodeNotFoundException(id);
    }

    return _toNodeView(node);
  }

  /// Returns the direct children of the specified branch.
  List<ProgressNodeView<T>> getChildren(NodeId branchId) {
    final branch = _getBranch(branchId);

    return List.unmodifiable(
      branch.childrenIds.map((id) => _toNodeView(_nodes[id]!)),
    );
  }

  /* INTERNAL CALCULATION & HELPER */

  void _completeSubtreeRecursive(NodeId id) {
    final node = _nodes[id];

    switch (node) {
      case _ProgressLeaf():
        node.progress = Progress.complete;

      case _ProgressBranch():
        for (final childId in node.childrenIds) {
          _completeSubtreeRecursive(childId);
        }

        _recalculateBranch(node);

      default:
        break;
    }
  }

  bool _isNodeComplete(_ProgressNode<T> node) {
    return switch (node) {
      _ProgressLeaf<T>() => node.progress.isComplete,
      _ProgressBranch<T>() =>
        node.childrenIds.isNotEmpty &&
            node.childrenIds.every((id) => _isNodeComplete(_nodes[id]!)),
    };
  }

  _ProgressBranch<T> _getBranch(NodeId id) {
    final node = _nodes[id];

    if (node == null) {
      throw NodeNotFoundException(id);
    }

    if (node is! _ProgressBranch<T>) {
      throw InvalidNodeOperationException('Node $id is not a branch.');
    }

    return node;
  }

  void _validateWeight(double weight) {
    if (!weight.isFinite || weight < 0) {
      throw ArgumentError.value(
        weight,
        'weight',
        'Weight must be finite and non-negative.',
      );
    }
  }

  void _validateMove(NodeId id, NodeId destinationId) {
    final node = _nodes[id];

    if (node == null) {
      throw NodeNotFoundException(id);
    }

    final destination = _nodes[destinationId];

    if (destination == null) {
      throw NodeNotFoundException(destinationId);
    }

    if (id == rootId) {
      throw InvalidNodeOperationException('Cannot move the root node.');
    }

    if (id == destinationId || _isDescendantOf(destinationId, id)) {
      throw InvalidNodeOperationException(
        'Cannot move a node inside itself or its descendant.',
      );
    }
  }

  void _validateTargetIsNotRoot(NodeId targetId) {
    if (targetId == rootId) {
      throw InvalidNodeOperationException(
        'Cannot move relative to the root node.',
      );
    }
  }

  void _recalculateAncestors(NodeId? startNodeId) {
    var currentId = startNodeId;

    while (currentId != null) {
      final current = _nodes[currentId]!;

      if (current is _ProgressBranch<T>) {
        _recalculateBranch(current);
      }

      currentId = current.parentId;
    }
  }

  void _recalculateBranch(_ProgressBranch<T> branch) {
    if (branch.childrenIds.isEmpty) {
      branch.aggregateProgress = Progress.zero;
      return;
    }

    var totalWeightedProgress = 0.0;
    var totalWeight = 0.0;

    for (final childId in branch.childrenIds) {
      final child = _nodes[childId]!;

      if (child.weight == 0) continue;

      totalWeightedProgress += child.progress.value * child.weight;
      totalWeight += child.weight;
    }

    if (totalWeight == 0) {
      branch.aggregateProgress = Progress.zero;
      return;
    }

    final result = totalWeightedProgress / totalWeight;

    branch.aggregateProgress = Progress(result.clamp(0.0, 1.0));
  }

  void _recalculateAllProgress() {
    void recalculate(_ProgressBranch<T> branch) {
      for (final childId in branch.childrenIds) {
        final child = _nodes[childId]!;

        if (child is _ProgressBranch<T>) {
          recalculate(child);
        }
      }

      _recalculateBranch(branch);
    }

    recalculate(_getBranch(rootId));
  }

  void _removeSubtree(NodeId id) {
    final node = _nodes[id]!;

    if (node is _ProgressBranch<T>) {
      for (final childId in List<NodeId>.of(node.childrenIds)) {
        _removeSubtree(childId);
      }
    }

    _nodes.remove(id);
  }

  void _resetBranch(_ProgressBranch<T> branch) {
    for (final childId in branch.childrenIds) {
      final child = _nodes[childId]!;

      if (child is _ProgressLeaf<T>) {
        child.progress = Progress.zero;
      } else {
        _resetBranch(child as _ProgressBranch<T>);
      }
    }

    _recalculateBranch(branch);
  }

  bool _isDescendantOf(NodeId nodeId, NodeId ancestorId) {
    var currentId = _nodes[nodeId]?.parentId;

    while (currentId != null) {
      if (currentId == ancestorId) return true;
      currentId = _nodes[currentId]?.parentId;
    }

    return false;
  }

  void _moveToPosition(
    NodeId id,
    _ProgressBranch<T> newParent,
    NodeId? targetId, {
    bool after = false,
  }) {
    final node = _nodes[id]!;
    final oldParent = _getBranch(node.parentId!);

    /// Remove from old position first.
    oldParent.childrenIds.remove(id);

    /// Find the insertion position after removal.
    final targetIndex = targetId == null
        ? newParent.childrenIds.length
        : newParent.childrenIds.indexOf(targetId) + (after ? 1 : 0);

    newParent.childrenIds.insert(targetIndex, id);
    node.parentId = newParent.id;

    /// Recalculate affected branches.
    _recalculateAncestors(oldParent.id);

    if (oldParent.id != newParent.id) {
      _recalculateAncestors(newParent.id);
    }
  }

  ProgressNodeView<T> _toNodeView(_ProgressNode<T> node) {
    if (node is _ProgressBranch<T>) {
      return ProgressBranchView<T>(
        id: node.id,
        parentId: node.parentId,
        label: node.label,
        weight: node.weight,
        progress: node.progress,
        availability: _getAvailability(node.id),
        isComplete: node.progress.isComplete,
        mode: node.mode,
        childrenIds: List.unmodifiable(node.childrenIds),
      );
    }

    final leaf = node as _ProgressLeaf<T>;

    return ProgressLeafView<T>(
      id: leaf.id,
      parentId: leaf.parentId,
      label: leaf.label,
      weight: leaf.weight,
      progress: leaf.progress,
      availability: _getAvailability(leaf.id),
      isComplete: leaf.progress.isComplete,
      value: leaf.value,
    );
  }

  ProgressAvailability _getAvailability(NodeId nodeId) {
    final node = _nodes[nodeId];

    if (node == null || node.progress.isComplete) {
      return ProgressAvailability.disabled;
    }

    if (node.parentId == null) {
      return ProgressAvailability.enabled;
    }

    final parent = _getBranch(node.parentId!);

    if (_getAvailability(parent.id) == ProgressAvailability.disabled) {
      return ProgressAvailability.disabled;
    }

    if (parent.mode == ProgressMode.parallel) {
      return ProgressAvailability.enabled;
    }

    /// Sequential: only the first incomplete child is enabled.
    for (final childId in parent.childrenIds) {
      final child = _nodes[childId]!;

      if (!child.progress.isComplete) {
        return childId == nodeId
            ? ProgressAvailability.enabled
            : ProgressAvailability.disabled;
      }
    }

    return ProgressAvailability.disabled;
  }
}
