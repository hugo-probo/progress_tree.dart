import 'package:progress_tree/progress_tree.dart';
import 'package:test/test.dart';

void main() {
  group('clone', () {
    late ProgressTree<String> tree;
    late NodeId branchId;
    late NodeId nestedBranchId;
    late NodeId firstLeafId;
    late NodeId secondLeafId;

    setUp(() {
      tree = ProgressTree<String>(
        rootLabel: 'Root',
        rootMode: ProgressMode.parallel,
      );

      branchId = tree.addBranch(
        parentId: tree.rootId,
        label: 'Branch A',
        mode: ProgressMode.sequential,
        weight: 2.0,
      );

      nestedBranchId = tree.addBranch(
        parentId: branchId,
        label: 'Nested Branch',
        mode: ProgressMode.parallel,
      );

      firstLeafId = tree.addLeaf(
        parentId: branchId,
        value: 'Task 1',
        label: 'First Task',
        progress: Progress(0.5),
      );

      secondLeafId = tree.addLeaf(
        parentId: branchId,
        value: 'Task 2',
        label: 'Second Task',
        progress: Progress.complete,
      );

      tree.addLeaf(
        parentId: nestedBranchId,
        value: 'Task 3',
        label: 'Third Task',
        progress: Progress(0.25),
      );
    });

    test('preserves tree structure and node properties', () {
      final clone = tree.clone();

      expect(clone.rootId, tree.rootId);
      expect(clone.nodeCount, tree.nodeCount);
      expect(clone.branchCount, tree.branchCount);
      expect(clone.leafCount, tree.leafCount);

      final originalNodes = tree.toNodes();
      final clonedNodes = clone.toNodes();

      expect(clonedNodes.length, originalNodes.length);

      for (var i = 0; i < originalNodes.length; i++) {
        final original = originalNodes[i];
        final cloned = clonedNodes[i];

        expect(cloned.runtimeType, original.runtimeType);
        expect(cloned.id, original.id);
        expect(cloned.parentId, original.parentId);
        expect(cloned.label, original.label);
        expect(cloned.weight, original.weight);

        if (original is ProgressBranchData<String> &&
            cloned is ProgressBranchData<String>) {
          expect(cloned.mode, original.mode);
        }

        if (original is ProgressLeafData<String> &&
            cloned is ProgressLeafData<String>) {
          expect(cloned.value, original.value);
          expect(cloned.progress.value, original.progress.value);
        }
      }
    });

    test('preserves child ordering', () {
      final clone = tree.clone();

      expect(
        clone.getChildren(tree.rootId).map((node) => node.id).toList(),
        tree.getChildren(tree.rootId).map((node) => node.id).toList(),
      );

      expect(
        clone.getChildren(branchId).map((node) => node.id).toList(),
        tree.getChildren(branchId).map((node) => node.id).toList(),
      );
    });

    test('preserves aggregate progress', () {
      final clone = tree.clone();

      expect(clone.overallProgress.value, tree.overallProgress.value);

      expect(
        clone.getNode(branchId).progress.value,
        tree.getNode(branchId).progress.value,
      );
    });

    test('mutating clone does not affect original', () {
      final clone = tree.clone();

      clone.updateProgress(firstLeafId, Progress.complete);
      clone.updateLabel(branchId, label: 'Updated Branch');
      clone.updateWeight(secondLeafId, 3.0);

      expect(tree.getNode(firstLeafId).progress.value, 0.5);

      expect(tree.getNode(branchId).label, 'Branch A');
      expect(tree.getNode(secondLeafId).weight, 1.0);
    });

    test('mutating original does not affect clone', () {
      final clone = tree.clone();

      tree.updateProgress(firstLeafId, Progress.zero);
      tree.updateLabel(branchId, label: 'Updated Branch');
      tree.updateWeight(secondLeafId, 3.0);

      expect(clone.getNode(firstLeafId).progress.value, 0.5);

      expect(clone.getNode(branchId).label, 'Branch A');
      expect(clone.getNode(secondLeafId).weight, 1.0);
    });

    test('adding nodes to clone does not affect original', () {
      final clone = tree.clone();

      clone.addLeaf(parentId: branchId, value: 'New Task');

      expect(
        clone.getChildren(branchId).length,
        tree.getChildren(branchId).length + 1,
      );

      expect(tree.nodeCount, 6);
      expect(clone.nodeCount, 7);
    });

    test('removing nodes from clone does not affect original', () {
      final clone = tree.clone();

      clone.remove(firstLeafId);

      expect(clone.containsNode(firstLeafId), isFalse);
      expect(tree.containsNode(firstLeafId), isTrue);
    });

    test('preserves null labels', () {
      final nullLabelId = tree.addLeaf(
        parentId: tree.rootId,
        value: 'Task without label',
      );

      final clone = tree.clone();

      expect(clone.getNode(nullLabelId).label, isNull);
    });
  });

  group('clone with mutable leaf values', () {
    test('retains references to original leaf values', () {
      final task = _MutableTask('Original');

      final tree = ProgressTree<_MutableTask>();

      final leafId = tree.addLeaf(parentId: tree.rootId, value: task);

      final clone = tree.clone();

      final originalValue =
          (tree.getNode(leafId) as ProgressLeafView<_MutableTask>).value;

      final clonedValue =
          (clone.getNode(leafId) as ProgressLeafView<_MutableTask>).value;

      expect(identical(originalValue, clonedValue), isTrue);
    });
  });
}

final class _MutableTask {
  String name;

  _MutableTask(this.name);
}
