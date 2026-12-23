import 'package:test/test.dart';
import 'package:progress_tree/progress_tree.dart';

void main() {
  group('Malformed tree restoration', () {
    test('throws when nodes contain a circular relationship', () {
      final rootId = NodeId.generate();
      final firstId = NodeId.generate();
      final secondId = NodeId.generate();

      final nodes = <ProgressNodeData<String>>[
        ProgressBranchData<String>(
          id: rootId,
          parentId: null,
          label: 'Root',
          weight: 1.0,
          mode: ProgressMode.parallel,
        ),
        ProgressBranchData<String>(
          id: firstId,
          parentId: secondId,
          label: 'First',
          weight: 1.0,
          mode: ProgressMode.parallel,
        ),
        ProgressBranchData<String>(
          id: secondId,
          parentId: firstId,
          label: 'Second',
          weight: 1.0,
          mode: ProgressMode.parallel,
        ),
      ];

      expect(
        () => ProgressTree<String>.fromNodes(nodes: nodes),
        throwsA(isA<InvalidProgressTreeException>()),
      );
    });
    test('rejects multiple root nodes', () {
      expect(
        () => ProgressTree<String>.fromNodes(
          nodes: [
            ProgressBranchData<String>(
              id: NodeId('root1'),
              parentId: null,
              label: 'Root 1',
              weight: 1,
              mode: ProgressMode.parallel,
            ),
            ProgressBranchData<String>(
              id: NodeId('root2'),
              parentId: null,
              label: 'Root 2',
              weight: 1,
              mode: ProgressMode.parallel,
            ),
          ],
        ),
        throwsA(isA<InvalidProgressTreeException>()),
      );
    });

    test('rejects a leaf as root', () {
      expect(
        () => ProgressTree<String>.fromNodes(
          nodes: [
            ProgressLeafData<String>(
              id: NodeId('root'),
              parentId: null,
              label: 'Root',
              weight: 1,
              value: 'Task',
              progress: Progress.zero,
            ),
          ],
        ),
        throwsA(isA<InvalidProgressTreeException>()),
      );
    });

    test('rejects a leaf as parent', () {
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
              id: NodeId('leaf1'),
              parentId: NodeId('root'),
              label: 'Leaf 1',
              weight: 1,
              value: 'Task 1',
              progress: Progress.zero,
            ),
            ProgressLeafData<String>(
              id: NodeId('leaf2'),
              parentId: NodeId('leaf1'),
              label: 'Leaf 2',
              weight: 1,
              value: 'Task 2',
              progress: Progress.zero,
            ),
          ],
        ),
        throwsA(isA<InvalidProgressTreeException>()),
      );
    });

    test('rejects a disconnected cycle', () {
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
            ProgressBranchData<String>(
              id: NodeId('branchA'),
              parentId: NodeId('branchB'),
              label: 'A',
              weight: 1,
              mode: ProgressMode.parallel,
            ),
            ProgressBranchData<String>(
              id: NodeId('branchB'),
              parentId: NodeId('branchA'),
              label: 'B',
              weight: 1,
              mode: ProgressMode.parallel,
            ),
          ],
        ),
        throwsA(isA<InvalidProgressTreeException>()),
      );
    });

    test('preserves sibling order during restoration', () {
      final tree = ProgressTree<String>.fromNodes(
        nodes: [
          ProgressBranchData<String>(
            id: NodeId('root'),
            parentId: null,
            label: 'Root',
            weight: 1,
            mode: ProgressMode.sequential,
          ),
          ProgressLeafData<String>(
            id: NodeId('a'),
            parentId: NodeId('root'),
            label: 'A',
            weight: 1,
            value: 'Task A',
            progress: Progress.zero,
          ),
          ProgressLeafData<String>(
            id: NodeId('b'),
            parentId: NodeId('root'),
            label: 'B',
            weight: 1,
            value: 'Task B',
            progress: Progress.zero,
          ),
          ProgressLeafData<String>(
            id: NodeId('c'),
            parentId: NodeId('root'),
            label: 'C',
            weight: 1,
            value: 'Task C',
            progress: Progress.zero,
          ),
        ],
      );

      final children = tree.getChildren(NodeId('root'));

      expect(children.map((node) => node.id).toList(), [
        NodeId('a'),
        NodeId('b'),
        NodeId('c'),
      ]);

      expect(children[0].availability, ProgressAvailability.enabled);
      expect(children[1].availability, ProgressAvailability.disabled);
      expect(children[2].availability, ProgressAvailability.disabled);
    });

    test('recalculates branch progress during restoration', () {
      final tree = ProgressTree<String>.fromNodes(
        nodes: [
          ProgressBranchData<String>(
            id: NodeId('root'),
            parentId: null,
            label: 'Root',
            weight: 1,
            mode: ProgressMode.parallel,
          ),
          ProgressLeafData<String>(
            id: NodeId('a'),
            parentId: NodeId('root'),
            label: 'A',
            weight: 1,
            value: 'Task A',
            progress: Progress.complete,
          ),
          ProgressLeafData<String>(
            id: NodeId('b'),
            parentId: NodeId('root'),
            label: 'B',
            weight: 1,
            value: 'Task B',
            progress: Progress.zero,
          ),
        ],
      );

      expect(tree.overallProgress, Progress(0.5));
      expect(tree.getRoot().progress, Progress(0.5));
    });

    test('recalculates nested branch progress during restoration', () {
      final tree = ProgressTree<String>.fromNodes(
        nodes: [
          ProgressBranchData<String>(
            id: NodeId('root'),
            parentId: null,
            label: 'Root',
            weight: 1,
            mode: ProgressMode.parallel,
          ),
          ProgressBranchData<String>(
            id: NodeId('branch'),
            parentId: NodeId('root'),
            label: 'Branch',
            weight: 1,
            mode: ProgressMode.parallel,
          ),
          ProgressLeafData<String>(
            id: NodeId('a'),
            parentId: NodeId('branch'),
            label: 'A',
            weight: 1,
            value: 'Task A',
            progress: Progress.complete,
          ),
          ProgressLeafData<String>(
            id: NodeId('b'),
            parentId: NodeId('branch'),
            label: 'B',
            weight: 1,
            value: 'Task B',
            progress: Progress.zero,
          ),
        ],
      );

      expect(tree.getNode(NodeId('branch')).progress, Progress(0.5));
      expect(tree.overallProgress, Progress(0.5));
    });

    test('handles zero-weight nodes during restoration', () {
      final tree = ProgressTree<String>.fromNodes(
        nodes: [
          ProgressBranchData<String>(
            id: NodeId('root'),
            parentId: null,
            label: 'Root',
            weight: 1,
            mode: ProgressMode.parallel,
          ),
          ProgressLeafData<String>(
            id: NodeId('a'),
            parentId: NodeId('root'),
            label: 'A',
            weight: 0,
            value: 'Task A',
            progress: Progress.complete,
          ),
          ProgressLeafData<String>(
            id: NodeId('b'),
            parentId: NodeId('root'),
            label: 'B',
            weight: 1,
            value: 'Task B',
            progress: Progress.zero,
          ),
        ],
      );

      expect(tree.overallProgress, Progress.zero);
    });

    test('returns zero progress when all child weights are zero', () {
      final tree = ProgressTree<String>.fromNodes(
        nodes: [
          ProgressBranchData<String>(
            id: NodeId('root'),
            parentId: null,
            label: 'Root',
            weight: 1,
            mode: ProgressMode.parallel,
          ),
          ProgressLeafData<String>(
            id: NodeId('a'),
            parentId: NodeId('root'),
            label: 'A',
            weight: 0,
            value: 'Task A',
            progress: Progress.complete,
          ),
          ProgressLeafData<String>(
            id: NodeId('b'),
            parentId: NodeId('root'),
            label: 'B',
            weight: 0,
            value: 'Task B',
            progress: Progress.complete,
          ),
        ],
      );

      expect(tree.overallProgress, Progress.zero);
    });

    test('preserves nested sibling order during restoration', () {
      final tree = ProgressTree<String>.fromNodes(
        nodes: [
          ProgressBranchData<String>(
            id: NodeId('root'),
            parentId: null,
            label: 'Root',
            weight: 1,
            mode: ProgressMode.parallel,
          ),
          ProgressBranchData<String>(
            id: NodeId('branch'),
            parentId: NodeId('root'),
            label: 'Branch',
            weight: 1,
            mode: ProgressMode.sequential,
          ),
          ProgressLeafData<String>(
            id: NodeId('a'),
            parentId: NodeId('branch'),
            label: 'A',
            weight: 1,
            value: 'A',
            progress: Progress.zero,
          ),
          ProgressLeafData<String>(
            id: NodeId('b'),
            parentId: NodeId('branch'),
            label: 'B',
            weight: 1,
            value: 'B',
            progress: Progress.zero,
          ),
        ],
      );

      final children = tree.getChildren(NodeId('branch'));

      expect(children.map((node) => node.id).toList(), [
        NodeId('a'),
        NodeId('b'),
      ]);

      expect(children[0].availability, ProgressAvailability.enabled);
      expect(children[1].availability, ProgressAvailability.disabled);
    });

    test('preserves completed leaf progress during restoration', () {
      final tree = ProgressTree<String>.fromNodes(
        nodes: [
          ProgressBranchData<String>(
            id: NodeId('root'),
            parentId: null,
            label: 'Root',
            weight: 1,
            mode: ProgressMode.sequential,
          ),
          ProgressLeafData<String>(
            id: NodeId('a'),
            parentId: NodeId('root'),
            label: 'A',
            weight: 1,
            value: 'Task A',
            progress: Progress.complete,
          ),
          ProgressLeafData<String>(
            id: NodeId('b'),
            parentId: NodeId('root'),
            label: 'B',
            weight: 1,
            value: 'Task B',
            progress: Progress.zero,
          ),
        ],
      );

      expect(tree.getNode(NodeId('a')).isComplete, isTrue);
      expect(
        tree.getNode(NodeId('a')).availability,
        ProgressAvailability.disabled,
      );
      expect(
        tree.getNode(NodeId('b')).availability,
        ProgressAvailability.enabled,
      );
    });
    test('preserves later progress while keeping later leaf disabled', () {
      final tree = ProgressTree<String>.fromNodes(
        nodes: [
          ProgressBranchData<String>(
            id: NodeId('root'),
            parentId: null,
            label: 'Root',
            weight: 1,
            mode: ProgressMode.sequential,
          ),
          ProgressLeafData<String>(
            id: NodeId('a'),
            parentId: NodeId('root'),
            label: 'A',
            weight: 1,
            value: 'Task A',
            progress: Progress.zero,
          ),
          ProgressLeafData<String>(
            id: NodeId('b'),
            parentId: NodeId('root'),
            label: 'B',
            weight: 1,
            value: 'Task B',
            progress: Progress.complete,
          ),
        ],
      );

      expect(
        tree.getNode(NodeId('a')).availability,
        ProgressAvailability.enabled,
      );
      expect(tree.getNode(NodeId('b')).progress, Progress.complete);
      expect(
        tree.getNode(NodeId('b')).availability,
        ProgressAvailability.disabled,
      );
    });
  });

  group('toNodes', () {
    test('exports the root branch', () {
      final tree = ProgressTree<String>(
        rootLabel: 'Project',
        rootMode: ProgressMode.sequential,
      );

      final nodes = tree.toNodes();

      expect(nodes, hasLength(1));

      final root = nodes.first as ProgressBranchData<String>;

      expect(root.id, tree.rootId);
      expect(root.parentId, isNull);
      expect(root.label, 'Project');
      expect(root.mode, ProgressMode.sequential);
    });

    test('preserves node data and hierarchy', () {
      final tree = ProgressTree<String>(
        rootLabel: 'Project',
        rootMode: ProgressMode.parallel,
      );

      final branch = tree.addBranch(
        parentId: tree.rootId,
        label: 'Development',
        weight: 2.0,
        mode: ProgressMode.sequential,
      );

      final leaf = tree.addLeaf(
        parentId: branch,
        value: 'Implement API',
        label: 'API',
        weight: 3.0,
        progress: Progress(0.5),
      );

      final nodes = tree.toNodes();

      expect(nodes, hasLength(3));

      final branchData = nodes[1] as ProgressBranchData<String>;
      final leafData = nodes[2] as ProgressLeafData<String>;

      expect(branchData.id, branch);
      expect(branchData.parentId, tree.rootId);
      expect(branchData.label, 'Development');
      expect(branchData.weight, 2.0);
      expect(branchData.mode, ProgressMode.sequential);

      expect(leafData.id, leaf);
      expect(leafData.parentId, branch);
      expect(leafData.label, 'API');
      expect(leafData.weight, 3.0);
      expect(leafData.value, 'Implement API');
      expect(leafData.progress, Progress(0.5));
    });

    test('preserves depth-first traversal and child order', () {
      final tree = ProgressTree<String>();

      final first = tree.addBranch(parentId: tree.rootId);
      final firstLeaf = tree.addLeaf(parentId: first, value: 'A');
      final secondLeaf = tree.addLeaf(parentId: first, value: 'B');

      final second = tree.addBranch(parentId: tree.rootId);
      final thirdLeaf = tree.addLeaf(parentId: second, value: 'C');

      final nodes = tree.toNodes();

      expect(nodes.map((node) => node.id).toList(), [
        tree.rootId,
        first,
        firstLeaf,
        secondLeaf,
        second,
        thirdLeaf,
      ]);
    });

    test('returns an unmodifiable list', () {
      final tree = ProgressTree<String>();

      final nodes = tree.toNodes();

      expect(() => nodes.clear(), throwsUnsupportedError);
    });
  });

  group('toNodes and fromNodes', () {
    test('preserves tree structure and progress after reconstruction', () {
      final original = ProgressTree<String>(
        rootLabel: 'Project',
        rootMode: ProgressMode.sequential,
      );

      final branch = original.addBranch(
        parentId: original.rootId,
        label: 'Development',
        mode: ProgressMode.parallel,
      );

      final first = original.addLeaf(
        parentId: branch,
        value: 'API',
        progress: Progress(0.5),
      );

      final second = original.addLeaf(
        parentId: branch,
        value: 'UI',
        progress: Progress(1.0),
      );

      final restored = ProgressTree<String>.fromNodes(
        nodes: original.toNodes(),
      );

      expect(restored.rootId, original.rootId);
      expect(restored.nodeCount, original.nodeCount);
      expect(restored.branchCount, original.branchCount);
      expect(restored.leafCount, original.leafCount);

      expect(restored.getNode(branch).label, 'Development');
      expect(restored.getNode(first).progress, Progress(0.5));
      expect(restored.getNode(second).progress, Progress.complete);

      expect(restored.overallProgress, original.overallProgress);
    });
  });
}
