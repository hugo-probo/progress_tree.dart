import 'package:test/test.dart';
import 'package:progress_tree/progress_tree.dart';

void main() {
  group('Invalid node operations', () {
    late ProgressTree<String> tree;
    late NodeId rootId;

    setUp(() {
      tree = ProgressTree<String>();
      rootId = tree.getRoot().id;
    });

    test('rejects adding a node to a nonexistent parent', () {
      expect(
        () => tree.addLeaf(parentId: NodeId('missing'), value: 'A'),
        throwsA(isA<NodeNotFoundException>()),
      );
    });

    test('rejects adding a child to a leaf', () {
      final leafId = tree.addLeaf(parentId: rootId, value: 'A');

      expect(
        () => tree.addLeaf(parentId: leafId, value: 'B'),
        throwsA(isA<InvalidNodeOperationException>()),
      );
    });

    test('rejects moving the root', () {
      final leafId = tree.addLeaf(parentId: rootId, value: 'A');

      expect(
        () => tree.moveInside(rootId, leafId),
        throwsA(isA<InvalidNodeOperationException>()),
      );
    });

    test('rejects moving a branch into its own descendant', () {
      final branchId = tree.addBranch(parentId: rootId);
      final childId = tree.addBranch(parentId: branchId);

      expect(
        () => tree.moveInside(branchId, childId),
        throwsA(isA<InvalidNodeOperationException>()),
      );
    });

    test('rejects moving a node before itself', () {
      final leafId = tree.addLeaf(parentId: rootId, value: 'A');

      expect(
        () => tree.moveBefore(leafId, leafId),
        throwsA(isA<InvalidNodeOperationException>()),
      );
    });

    test('rejects moving a node after itself', () {
      final leafId = tree.addLeaf(parentId: rootId, value: 'A');

      expect(
        () => tree.moveAfter(leafId, leafId),
        throwsA(isA<InvalidNodeOperationException>()),
      );
    });

    test('rejects moving a leaf inside another leaf', () {
      final a = tree.addLeaf(parentId: rootId, value: 'A');
      final branchId = tree.addBranch(parentId: rootId);
      final b = tree.addLeaf(parentId: branchId, value: 'B');

      expect(
        () => tree.moveInside(b, a),
        throwsA(isA<InvalidNodeOperationException>()),
      );
    });
  });

  group('ProgressTree exceptions', () {
    test('NodeNotFoundException stores node ID and formats message', () {
      final id = NodeId('missing');
      final exception = NodeNotFoundException(id);

      expect(exception.nodeId, id);
      expect(exception.message, 'Node not found: missing');
      expect(exception.toString(), 'Node not found: missing');
    });

    test('InvalidNodeOperationException formats message', () {
      const exception = InvalidNodeOperationException('Invalid operation');

      expect(exception.message, 'Invalid operation');
      expect(exception.toString(), 'Invalid operation');
    });

    test('InvalidProgressTreeException formats message', () {
      const exception = InvalidProgressTreeException('Invalid tree');

      expect(exception.message, 'Invalid tree');
      expect(exception.toString(), 'Invalid tree');
    });
  });
}
