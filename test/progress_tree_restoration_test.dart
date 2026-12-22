import 'package:test/test.dart';
import 'package:progress_tree/progress_tree.dart';

void main() {
  group('Malformed tree restoration', () {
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
}
