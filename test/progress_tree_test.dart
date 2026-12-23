import 'package:test/test.dart';
import 'package:progress_tree/progress_tree.dart';

void main() {
  group('ProgressTree creation', () {
    test('creates a root branch', () {
      final tree = ProgressTree<String>();

      final root = tree.getRoot();

      expect(root, isA<ProgressBranchView<String>>());
      expect(root.parentId, isNull);
      expect(root.progress, Progress.zero);
      expect(root.isComplete, isFalse);
      expect(tree.nodeCount, 1);
      expect(tree.branchCount, 1);
      expect(tree.leafCount, 0);
    });

    test('creates root with custom label and mode', () {
      final tree = ProgressTree<String>(
        rootLabel: 'Project',
        rootMode: ProgressMode.sequential,
      );

      final root = tree.getRoot() as ProgressBranchView<String>;

      expect(root.label, 'Project');
      expect(root.mode, ProgressMode.sequential);
    });

    test('generates unique root IDs', () {
      final first = ProgressTree<String>();
      final second = ProgressTree<String>();

      expect(first.getRoot().id, isNot(second.getRoot().id));
    });
  });

  group('Adding nodes', () {
    test('adds a branch to the root', () {
      final tree = ProgressTree<String>();

      final id = tree.addBranch(
        parentId: tree.getRoot().id,
        label: 'Development',
      );

      final node = tree.getNode(id);

      expect(node, isA<ProgressBranchView<String>>());
      expect(node.label, 'Development');
      expect(node.parentId, tree.getRoot().id);
      expect(tree.branchCount, 2);
    });

    test('adds a leaf to a branch', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final branchId = tree.addBranch(parentId: rootId);
      final leafId = tree.addLeaf(parentId: branchId, value: 'Task A');

      final node = tree.getNode(leafId);

      expect(node, isA<ProgressLeafView<String>>());
      expect((node as ProgressLeafView<String>).value, 'Task A');
      expect(node.parentId, branchId);
      expect(tree.leafCount, 1);
    });

    test('preserves child insertion order', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final a = tree.addLeaf(parentId: rootId, value: 'A');
      final b = tree.addLeaf(parentId: rootId, value: 'B');
      final c = tree.addLeaf(parentId: rootId, value: 'C');

      final children = tree.getChildren(rootId);

      expect(children.map((node) => node.id).toList(), [a, b, c]);
    });

    test('supports multiple independent checklists', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final first = tree.addBranch(parentId: rootId, label: 'Checklist A');

      final second = tree.addBranch(parentId: rootId, label: 'Checklist B');

      tree.addLeaf(parentId: first, value: 'A1');
      tree.addLeaf(parentId: first, value: 'A2');
      tree.addLeaf(parentId: second, value: 'B1');
      tree.addLeaf(parentId: second, value: 'B2');

      expect(tree.branchCount, 3);
      expect(tree.leafCount, 4);
      expect(tree.nodeCount, 7);
    });

    test('throws when adding a branch with an existing ID', () {
      final tree = ProgressTree<String>();

      final branchId = tree.addBranch(
        parentId: tree.rootId,
        id: NodeId('existing'),
      );

      expect(
        () => tree.addBranch(parentId: tree.rootId, id: branchId),
        throwsA(isA<InvalidNodeOperationException>()),
      );
    });

    test('throws when adding a leaf with an existing ID', () {
      final tree = ProgressTree<String>();

      final leafId = tree.addLeaf(
        parentId: tree.rootId,
        value: 'Task A',
        id: NodeId('existing'),
      );

      expect(
        () => tree.addLeaf(parentId: tree.rootId, value: 'Task B', id: leafId),
        throwsA(isA<InvalidNodeOperationException>()),
      );
    });
  });

  group('Progress aggregation', () {
    test('empty branch has zero progress', () {
      final tree = ProgressTree<String>();

      expect(tree.overallProgress, Progress.zero);
    });

    test('calculates progress from equally weighted children', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      tree.addLeaf(parentId: rootId, value: 'A', progress: Progress(0.5));

      tree.addLeaf(parentId: rootId, value: 'B', progress: Progress(1.0));

      expect(tree.overallProgress.value, closeTo(0.75, 0.000001));
    });

    test('calculates weighted progress', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      tree.addLeaf(
        parentId: rootId,
        value: 'A',
        weight: 1,
        progress: Progress(0.5),
      );

      tree.addLeaf(
        parentId: rootId,
        value: 'B',
        weight: 3,
        progress: Progress(1.0),
      );

      expect(tree.overallProgress.value, closeTo(0.875, 0.000001));
    });

    test('ignores zero-weight children in aggregation', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      tree.addLeaf(
        parentId: rootId,
        value: 'A',
        weight: 0,
        progress: Progress(0),
      );

      tree.addLeaf(
        parentId: rootId,
        value: 'B',
        weight: 1,
        progress: Progress(1),
      );

      expect(tree.overallProgress, Progress.complete);
    });

    test('returns zero when all child weights are zero', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      tree.addLeaf(
        parentId: rootId,
        value: 'A',
        weight: 0,
        progress: Progress(1),
      );

      expect(tree.overallProgress, Progress.zero);
    });

    test('recalculates parent progress after updating a leaf', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final leafId = tree.addLeaf(parentId: rootId, value: 'A');

      tree.updateProgress(leafId, Progress(0.5));

      expect(tree.overallProgress.value, closeTo(0.5, 0.000001));
    });

    test('recalculates ancestors after nested progress changes', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final branchId = tree.addBranch(parentId: rootId);

      final leafId = tree.addLeaf(
        parentId: branchId,
        value: 'A',
        progress: Progress(0.8),
      );

      expect(tree.overallProgress.value, closeTo(0.8, 0.000001));

      tree.updateProgress(leafId, Progress(0.2));

      expect(tree.overallProgress.value, closeTo(0.2, 0.000001));
    });

    test('updates aggregate progress after changing weight', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      tree.addLeaf(parentId: rootId, value: 'A', progress: Progress(0));

      final b = tree.addLeaf(
        parentId: rootId,
        value: 'B',
        progress: Progress(1),
      );

      tree.updateWeight(b, 3);

      expect(tree.overallProgress.value, closeTo(0.75, 0.000001));
    });

    test('updates aggregate progress after adding and removing nodes', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final a = tree.addLeaf(
        parentId: rootId,
        value: 'A',
        progress: Progress(0),
      );

      tree.addLeaf(parentId: rootId, value: 'B', progress: Progress(1));

      expect(tree.overallProgress.value, closeTo(0.5, 0.000001));

      tree.remove(a);

      expect(tree.overallProgress, Progress.complete);
    });
  });
  group('Availability', () {
    test('parallel branch enables all incomplete children', () {
      final tree = ProgressTree<String>(rootMode: ProgressMode.parallel);

      final rootId = tree.getRoot().id;

      final a = tree.addLeaf(parentId: rootId, value: 'A');
      final b = tree.addLeaf(parentId: rootId, value: 'B');
      final c = tree.addLeaf(parentId: rootId, value: 'C');

      expect(tree.getNode(a).availability, ProgressAvailability.enabled);
      expect(tree.getNode(b).availability, ProgressAvailability.enabled);
      expect(tree.getNode(c).availability, ProgressAvailability.enabled);
    });

    test('sequential branch enables only first incomplete child', () {
      final tree = ProgressTree<String>(rootMode: ProgressMode.sequential);

      final rootId = tree.getRoot().id;

      final a = tree.addLeaf(parentId: rootId, value: 'A');
      final b = tree.addLeaf(parentId: rootId, value: 'B');
      final c = tree.addLeaf(parentId: rootId, value: 'C');

      expect(tree.getNode(a).availability, ProgressAvailability.enabled);
      expect(tree.getNode(b).availability, ProgressAvailability.disabled);
      expect(tree.getNode(c).availability, ProgressAvailability.disabled);
    });

    test('enables next child when previous child completes', () {
      final tree = ProgressTree<String>(rootMode: ProgressMode.sequential);

      final rootId = tree.getRoot().id;

      final a = tree.addLeaf(parentId: rootId, value: 'A');
      final b = tree.addLeaf(parentId: rootId, value: 'B');

      tree.updateProgress(a, Progress.complete);

      expect(tree.getNode(a).availability, ProgressAvailability.disabled);
      expect(tree.getNode(b).availability, ProgressAvailability.enabled);
    });

    test('disables completed nodes', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final a = tree.addLeaf(parentId: rootId, value: 'A');

      tree.updateProgress(a, Progress.complete);

      expect(tree.getNode(a).isComplete, isTrue);
      expect(tree.getNode(a).availability, ProgressAvailability.disabled);
    });

    test('allows progress updates on disabled nodes', () {
      final tree = ProgressTree<String>(rootMode: ProgressMode.sequential);

      final rootId = tree.getRoot().id;

      tree.addLeaf(parentId: rootId, value: 'A');
      final b = tree.addLeaf(parentId: rootId, value: 'B');

      expect(tree.getNode(b).availability, ProgressAvailability.disabled);

      tree.updateProgress(b, Progress(0.5));

      expect(tree.getNode(b).progress.value, closeTo(0.5, 0.000001));
    });

    test('nested availability respects parent availability', () {
      final tree = ProgressTree<String>(rootMode: ProgressMode.sequential);

      final rootId = tree.getRoot().id;

      final first = tree.addBranch(parentId: rootId);
      final second = tree.addBranch(parentId: rootId);

      final firstLeaf = tree.addLeaf(parentId: first, value: 'A');
      final secondLeaf = tree.addLeaf(parentId: second, value: 'B');

      expect(
        tree.getNode(firstLeaf).availability,
        ProgressAvailability.enabled,
      );
      expect(
        tree.getNode(secondLeaf).availability,
        ProgressAvailability.disabled,
      );
    });

    test('empty branch blocks later siblings in sequential mode', () {
      final tree = ProgressTree<String>(rootMode: ProgressMode.sequential);

      final rootId = tree.getRoot().id;

      final empty = tree.addBranch(parentId: rootId);
      final later = tree.addLeaf(parentId: rootId, value: 'Later');

      expect(tree.getNode(empty).availability, ProgressAvailability.enabled);
      expect(tree.getNode(later).availability, ProgressAvailability.disabled);
    });

    test('zero-weight nodes still participate in availability', () {
      final tree = ProgressTree<String>(rootMode: ProgressMode.sequential);

      final rootId = tree.getRoot().id;

      tree.addLeaf(parentId: rootId, value: 'A', weight: 0);
      final b = tree.addLeaf(parentId: rootId, value: 'B');

      expect(tree.getNode(b).availability, ProgressAvailability.disabled);
    });
  });

  group('Node updates', () {
    test('updates label', () {
      final tree = ProgressTree<String>();
      final id = tree.addLeaf(
        parentId: tree.getRoot().id,
        value: 'A',
        label: 'Old',
      );

      tree.updateLabel(id, label: 'New');

      expect(tree.getNode(id).label, 'New');
    });

    test('throws when updating the label of a nonexistent node', () {
      final tree = ProgressTree<String>();
      final unknownId = NodeId.generate();

      expect(
        () => tree.updateLabel(unknownId, label: 'Updated label'),
        throwsA(isA<NodeNotFoundException>()),
      );
    });

    test('updates leaf value', () {
      final tree = ProgressTree<String>();
      final id = tree.addLeaf(parentId: tree.getRoot().id, value: 'Old');

      tree.updateValue(id, 'New');

      expect((tree.getNode(id) as ProgressLeafView<String>).value, 'New');
    });

    test('updates branch mode', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final branchId = tree.addBranch(
        parentId: rootId,
        mode: ProgressMode.parallel,
      );

      tree.updateMode(branchId, ProgressMode.sequential);

      final branch = tree.getNode(branchId) as ProgressBranchView<String>;

      expect(branch.mode, ProgressMode.sequential);
    });

    test('throws when updating mode of a leaf node', () {
      final tree = ProgressTree<String>();

      final leafId = tree.addLeaf(parentId: tree.rootId, value: 'Task');

      expect(
        () => tree.updateMode(leafId, ProgressMode.sequential),
        throwsA(isA<InvalidNodeOperationException>()),
      );
    });
  });

  group('Moving nodes', () {
    test('moves a node before another node', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final a = tree.addLeaf(parentId: rootId, value: 'A');
      final b = tree.addLeaf(parentId: rootId, value: 'B');
      final c = tree.addLeaf(parentId: rootId, value: 'C');

      tree.moveBefore(c, a);

      expect(tree.getChildren(rootId).map((node) => node.id).toList(), [
        c,
        a,
        b,
      ]);
    });

    test('moves a node after another node', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final a = tree.addLeaf(parentId: rootId, value: 'A');
      final b = tree.addLeaf(parentId: rootId, value: 'B');
      final c = tree.addLeaf(parentId: rootId, value: 'C');

      tree.moveAfter(a, c);

      expect(tree.getChildren(rootId).map((node) => node.id).toList(), [
        b,
        c,
        a,
      ]);
    });

    test('moves a branch inside another branch', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final a = tree.addBranch(parentId: rootId, label: 'A');
      final b = tree.addBranch(parentId: rootId, label: 'B');

      tree.moveInside(a, b);

      expect(tree.getNode(a).parentId, b);
      expect(tree.getChildren(rootId).map((node) => node.id).toList(), [b]);
      expect(tree.getChildren(b).map((node) => node.id).toList(), [a]);
    });

    test('preserves subtree when moving a branch', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final a = tree.addBranch(parentId: rootId);
      final b = tree.addBranch(parentId: rootId);
      final leaf = tree.addLeaf(parentId: a, value: 'Task');

      tree.moveInside(a, b);

      expect(tree.containsNode(a), isTrue);
      expect(tree.containsNode(leaf), isTrue);
      expect(tree.getNode(leaf).parentId, a);
    });
  });

  group('Removing nodes', () {
    test('removes a leaf', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final id = tree.addLeaf(parentId: rootId, value: 'A');

      tree.remove(id);

      expect(tree.containsNode(id), isFalse);
      expect(tree.leafCount, 0);
      expect(tree.getChildren(rootId), isEmpty);
    });

    test('removes a branch and its descendants', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final branch = tree.addBranch(parentId: rootId);
      final leaf = tree.addLeaf(parentId: branch, value: 'A');

      tree.remove(branch);

      expect(tree.containsNode(branch), isFalse);
      expect(tree.containsNode(leaf), isFalse);
      expect(tree.nodeCount, 1);
      expect(tree.branchCount, 1);
      expect(tree.leafCount, 0);
    });

    test('recalculates progress after removing a node', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final a = tree.addLeaf(
        parentId: rootId,
        value: 'A',
        progress: Progress(0),
      );

      tree.addLeaf(parentId: rootId, value: 'B', progress: Progress(1));

      tree.remove(a);

      expect(tree.overallProgress, Progress.complete);
    });
  });

  group('Reset and clear', () {
    test('resetProgress resets all leaf progress', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final a = tree.addLeaf(
        parentId: rootId,
        value: 'A',
        progress: Progress.complete,
      );

      final b = tree.addLeaf(
        parentId: rootId,
        value: 'B',
        progress: Progress(0.5),
      );

      tree.resetProgress();

      expect(tree.getNode(a).progress, Progress.zero);
      expect(tree.getNode(b).progress, Progress.zero);
      expect(tree.overallProgress, Progress.zero);
    });

    test('clear removes all descendants but preserves root', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      tree.addBranch(parentId: rootId);
      tree.addLeaf(parentId: rootId, value: 'A');

      tree.clear();

      expect(tree.nodeCount, 1);
      expect(tree.branchCount, 1);
      expect(tree.leafCount, 0);
      expect(tree.getRoot().id, rootId);
      expect(tree.getChildren(rootId), isEmpty);
    });
  });

  group('Queries', () {
    test('containsNode identifies existing and removed nodes', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final id = tree.addLeaf(parentId: rootId, value: 'A');

      expect(tree.containsNode(id), isTrue);

      tree.remove(id);

      expect(tree.containsNode(id), isFalse);
    });

    test('getNode returns null for unknown ID', () {
      final tree = ProgressTree<String>();
      expect(
        () => tree.getNode(NodeId('unknown')),
        throwsA(isA<NodeNotFoundException>()),
      );
    });

    test('getChildren returns only direct children', () {
      final tree = ProgressTree<String>();
      final rootId = tree.getRoot().id;

      final branch = tree.addBranch(parentId: rootId);
      tree.addLeaf(parentId: branch, value: 'Nested');
      final direct = tree.addLeaf(parentId: rootId, value: 'Direct');

      final children = tree.getChildren(rootId);

      expect(children.length, 2);
      expect(children.map((node) => node.id), contains(direct));
      expect(
        children.map((node) => node.id),
        isNot(contains(tree.getChildren(branch).first.id)),
      );
    });
  });

  group('Restoration', () {
    test('restores a tree from node data', () {
      final rootId = NodeId('root');
      final leafId = NodeId('leaf');

      final tree = ProgressTree<String>.fromNodes(
        nodes: [
          ProgressBranchData<String>(
            id: rootId,
            parentId: null,
            label: 'Project',
            weight: 1,
            mode: ProgressMode.parallel,
          ),
          ProgressLeafData<String>(
            id: leafId,
            parentId: rootId,
            label: 'Task',
            weight: 1,
            value: 'Task A',
            progress: Progress(0.5),
          ),
        ],
      );

      expect(tree.getRoot().id, rootId);
      expect(tree.containsNode(leafId), isTrue);
      expect(tree.overallProgress.value, closeTo(0.5, 0.000001));
    });

    test('restores nested aggregate progress correctly', () {
      final rootId = NodeId('root');
      final branchId = NodeId('branch');
      final leafId = NodeId('leaf');

      final tree = ProgressTree<String>.fromNodes(
        nodes: [
          ProgressBranchData<String>(
            id: rootId,
            parentId: null,
            label: 'Root',
            weight: 1,
            mode: ProgressMode.parallel,
          ),
          ProgressBranchData<String>(
            id: branchId,
            parentId: rootId,
            label: 'Branch',
            weight: 1,
            mode: ProgressMode.parallel,
          ),
          ProgressLeafData<String>(
            id: leafId,
            parentId: branchId,
            label: 'Leaf',
            weight: 1,
            value: 'Task',
            progress: Progress(0.75),
          ),
        ],
      );

      expect(tree.overallProgress.value, closeTo(0.75, 0.000001));
    });

    test('restores child ordering from input order', () {
      final rootId = NodeId('root');
      final a = NodeId('a');
      final b = NodeId('b');

      final tree = ProgressTree<String>.fromNodes(
        nodes: [
          ProgressBranchData<String>(
            id: rootId,
            parentId: null,
            label: 'Root',
            weight: 1,
            mode: ProgressMode.parallel,
          ),
          ProgressLeafData<String>(
            id: a,
            parentId: rootId,
            label: 'A',
            weight: 1,
            value: 'A',
            progress: Progress.zero,
          ),
          ProgressLeafData<String>(
            id: b,
            parentId: rootId,
            label: 'B',
            weight: 1,
            value: 'B',
            progress: Progress.zero,
          ),
        ],
      );

      expect(tree.getChildren(rootId).map((node) => node.id).toList(), [a, b]);
    });

    test('rejects an empty node list', () {
      expect(
        () => ProgressTree<String>.fromNodes(nodes: []),
        throwsA(isA<InvalidProgressTreeException>()),
      );
    });

    test('rejects duplicate node IDs', () {
      final id = NodeId('duplicate');

      expect(
        () => ProgressTree<String>.fromNodes(
          nodes: [
            ProgressBranchData<String>(
              id: id,
              parentId: null,
              label: 'Root',
              weight: 1,
              mode: ProgressMode.parallel,
            ),
            ProgressLeafData<String>(
              id: id,
              parentId: id,
              label: 'Duplicate',
              weight: 1,
              value: 'A',
              progress: Progress.zero,
            ),
          ],
        ),
        throwsA(isA<InvalidProgressTreeException>()),
      );
    });

    test('rejects a missing parent', () {
      expect(
        () => ProgressTree<String>.fromNodes(
          nodes: [
            ProgressBranchData<String>(
              id: NodeId('root'),
              parentId: null,
              label: 'Root',
              weight: 1,
              mode: ProgressMode.parallel,
            ),
            ProgressLeafData<String>(
              id: NodeId('leaf'),
              parentId: NodeId('missing'),
              label: 'Leaf',
              weight: 1,
              value: 'A',
              progress: Progress.zero,
            ),
          ],
        ),
        throwsA(isA<InvalidProgressTreeException>()),
      );
    });
  });

  group('Missing coverage', () {
    group('fromNodes validation', () {
      test('rejects invalid node weight', () {
        final rootId = NodeId('root');
        final leafId = NodeId('leaf');

        expect(
          () => ProgressTree<String>.fromNodes(
            nodes: [
              ProgressBranchData<String>(
                id: rootId,
                parentId: null,
                label: 'Root',
                weight: 1.0,
                mode: ProgressMode.parallel,
              ),
              ProgressLeafData<String>(
                id: leafId,
                parentId: rootId,
                label: 'Leaf',
                weight: -1.0,
                value: 'A',
                progress: Progress.zero,
              ),
            ],
          ),
          throwsA(isA<InvalidProgressTreeException>()),
        );
      });

      test('rejects a node that is its own parent', () {
        final rootId = NodeId('root');
        final branchId = NodeId('branch');

        expect(
          () => ProgressTree<String>.fromNodes(
            nodes: [
              ProgressBranchData<String>(
                id: rootId,
                parentId: null,
                label: 'Root',
                weight: 1.0,
                mode: ProgressMode.parallel,
              ),
              ProgressBranchData<String>(
                id: branchId,
                parentId: branchId,
                label: 'Branch',
                weight: 1.0,
                mode: ProgressMode.parallel,
              ),
            ],
          ),
          throwsA(isA<InvalidProgressTreeException>()),
        );
      });
    });

    group('isComplete', () {
      test('returns false when root has no children', () {
        final tree = ProgressTree<String>();

        expect(tree.isComplete, isFalse);
      });

      test('returns true when all leaves are complete', () {
        final tree = ProgressTree<String>();

        tree.addLeaf(
          parentId: tree.rootId,
          value: 'A',
          progress: Progress.complete,
        );

        tree.addLeaf(
          parentId: tree.rootId,
          value: 'B',
          progress: Progress.complete,
        );

        expect(tree.isComplete, isTrue);
      });

      test('returns false when at least one leaf is incomplete', () {
        final tree = ProgressTree<String>();

        tree.addLeaf(
          parentId: tree.rootId,
          value: 'A',
          progress: Progress.complete,
        );

        tree.addLeaf(
          parentId: tree.rootId,
          value: 'B',
          progress: Progress.zero,
        );

        expect(tree.isComplete, isFalse);
      });
    });

    group('updateProgress', () {
      test('throws when node does not exist', () {
        final tree = ProgressTree<String>();

        expect(
          () => tree.updateProgress(NodeId('unknown'), Progress.complete),
          throwsA(isA<NodeNotFoundException>()),
        );
      });

      test('throws when attempting to update branch progress', () {
        final tree = ProgressTree<String>();

        expect(
          () => tree.updateProgress(tree.rootId, Progress.complete),
          throwsA(isA<InvalidNodeOperationException>()),
        );
      });
    });

    group('updateWeight', () {
      test('throws when node does not exist', () {
        final tree = ProgressTree<String>();

        expect(
          () => tree.updateWeight(NodeId('unknown'), 2.0),
          throwsA(isA<NodeNotFoundException>()),
        );
      });
    });

    group('updateMode', () {
      test('throws when node does not exist', () {
        final tree = ProgressTree<String>();

        expect(
          () => tree.updateMode(NodeId('unknown'), ProgressMode.sequential),
          throwsA(isA<NodeNotFoundException>()),
        );
      });
    });

    group('updateValue', () {
      test('throws when node does not exist', () {
        final tree = ProgressTree<String>();

        expect(
          () => tree.updateValue(NodeId('unknown'), 'Updated'),
          throwsA(isA<NodeNotFoundException>()),
        );
      });

      test('throws when attempting to update branch value', () {
        final tree = ProgressTree<String>();

        expect(
          () => tree.updateValue(tree.rootId, 'Updated'),
          throwsA(isA<InvalidNodeOperationException>()),
        );
      });
    });

    group('remove', () {
      test('throws when node does not exist', () {
        final tree = ProgressTree<String>();

        expect(
          () => tree.remove(NodeId('unknown')),
          throwsA(isA<NodeNotFoundException>()),
        );
      });

      test('throws when attempting to remove root', () {
        final tree = ProgressTree<String>();

        expect(
          () => tree.remove(tree.rootId),
          throwsA(isA<InvalidNodeOperationException>()),
        );
      });
    });

    group('moveInside validation', () {
      test('throws when source node does not exist', () {
        final tree = ProgressTree<String>();

        expect(
          () => tree.moveInside(NodeId('unknown'), tree.rootId),
          throwsA(isA<NodeNotFoundException>()),
        );
      });

      test('throws when destination node does not exist', () {
        final tree = ProgressTree<String>();
        final leafId = tree.addLeaf(parentId: tree.rootId, value: 'A');

        expect(
          () => tree.moveInside(leafId, NodeId('unknown')),
          throwsA(isA<NodeNotFoundException>()),
        );
      });
    });

    group('resetProgress', () {
      test('resets progress inside nested branches', () {
        final tree = ProgressTree<String>();

        final branchId = tree.addBranch(parentId: tree.rootId);

        final nestedBranchId = tree.addBranch(parentId: branchId);

        final leafId = tree.addLeaf(
          parentId: nestedBranchId,
          value: 'A',
          progress: Progress.complete,
        );

        tree.resetProgress();

        expect(tree.getNode(leafId).progress, Progress.zero);
      });
    });
  });

  group('completeSubtree', () {
    test('completes a leaf', () {
      final tree = ProgressTree<String>();
      final leafId = tree.addLeaf(
        parentId: tree.rootId,
        value: 'Task',
        progress: Progress(0.3),
      );

      tree.completeSubtree(leafId);

      expect(tree.getNode(leafId).progress, Progress.complete);
      expect(tree.overallProgress, Progress.complete);
    });

    test('completes all leaves in a branch', () {
      final tree = ProgressTree<String>();
      final branchId = tree.addBranch(parentId: tree.rootId);

      final first = tree.addLeaf(
        parentId: branchId,
        value: 'Task A',
        progress: Progress(0.2),
      );

      final second = tree.addLeaf(
        parentId: branchId,
        value: 'Task B',
        progress: Progress(0.5),
      );

      tree.completeSubtree(branchId);

      expect(tree.getNode(first).progress, Progress.complete);
      expect(tree.getNode(second).progress, Progress.complete);
      expect(tree.getNode(branchId).progress, Progress.complete);
    });

    test('completes nested branches recursively', () {
      final tree = ProgressTree<String>();

      final branch = tree.addBranch(parentId: tree.rootId);
      final nested = tree.addBranch(parentId: branch);

      final first = tree.addLeaf(parentId: nested, value: 'Task A');

      final second = tree.addLeaf(parentId: branch, value: 'Task B');

      tree.completeSubtree(branch);

      expect(tree.getNode(first).progress, Progress.complete);
      expect(tree.getNode(second).progress, Progress.complete);
      expect(tree.getNode(branch).progress, Progress.complete);
      expect(tree.getNode(nested).progress, Progress.complete);
    });

    test('does not affect nodes outside the specified subtree', () {
      final tree = ProgressTree<String>();

      final target = tree.addBranch(parentId: tree.rootId);
      final other = tree.addLeaf(parentId: tree.rootId, value: 'Other');

      final targetLeaf = tree.addLeaf(parentId: target, value: 'Target');

      tree.completeSubtree(target);

      expect(tree.getNode(targetLeaf).progress, Progress.complete);
      expect(tree.getNode(other).progress, Progress.zero);
    });

    test('completes an empty branch without errors', () {
      final tree = ProgressTree<String>();
      final branch = tree.addBranch(parentId: tree.rootId);

      expect(() => tree.completeSubtree(branch), returnsNormally);
    });
  });
}
