import 'package:test/test.dart';
import 'package:progress_tree/progress_tree.dart';

void main() {
  group('moveBefore', () {
    test('throws when target is the root node', () {
      final tree = ProgressTree<String>();
      final first = tree.addLeaf(parentId: tree.rootId, value: 'First');

      expect(
        () => tree.moveBefore(first, tree.rootId),
        throwsA(isA<InvalidNodeOperationException>()),
      );
    });
  });

  group('moveAfter', () {
    test('throws when target is the root node', () {
      final tree = ProgressTree<String>();
      final first = tree.addLeaf(parentId: tree.rootId, value: 'First');

      expect(
        () => tree.moveAfter(first, tree.rootId),
        throwsA(isA<InvalidNodeOperationException>()),
      );
    });
  });
  group('Weight validation', () {
    late ProgressTree<String> tree;
    late NodeId rootId;

    setUp(() {
      tree = ProgressTree<String>();
      rootId = tree.getRoot().id;
    });

    test('rejects negative weight when adding a leaf', () {
      expect(
        () => tree.addLeaf(parentId: rootId, value: 'A', weight: -1),
        throwsArgumentError,
      );
    });

    test('rejects NaN weight', () {
      expect(
        () => tree.addLeaf(parentId: rootId, value: 'A', weight: double.nan),
        throwsArgumentError,
      );
    });

    test('rejects infinite weight', () {
      expect(
        () =>
            tree.addLeaf(parentId: rootId, value: 'A', weight: double.infinity),
        throwsArgumentError,
      );
    });

    test('accepts zero weight', () {
      final id = tree.addLeaf(parentId: rootId, value: 'A', weight: 0);

      expect(tree.containsNode(id), isTrue);
    });

    test('rejects negative weight when updating', () {
      final id = tree.addLeaf(parentId: rootId, value: 'A');

      expect(() => tree.updateWeight(id, -1), throwsArgumentError);
    });
  });

  group('Progress validation', () {
    test('rejects progress below zero', () {
      expect(() => Progress(-0.1), throwsArgumentError);
    });

    test('rejects progress above one', () {
      expect(() => Progress(1.1), throwsArgumentError);
    });

    test('rejects NaN progress', () {
      expect(() => Progress(double.nan), throwsArgumentError);
    });

    test('rejects infinite progress', () {
      expect(() => Progress(double.infinity), throwsArgumentError);
    });

    test('accepts boundary values', () {
      expect(Progress(0), Progress.zero);
      expect(Progress(1), Progress.complete);
    });
  });

  group('Progress properties and equality', () {
    test('isZero identifies zero progress', () {
      expect(Progress.zero.isZero, isTrue);
      expect(Progress(0.5).isZero, isFalse);
    });

    test('isComplete identifies completed progress', () {
      expect(Progress.complete.isComplete, isTrue);
      expect(Progress(0.5).isComplete, isFalse);
    });

    test('supports value equality', () {
      expect(Progress(0.5), Progress(0.5));
      expect(Progress(0.5), isNot(Progress(0.6)));
    });

    test('supports identity equality', () {
      const progress = Progress.zero;
      expect(progress == progress, isTrue);
    });

    test('equal progress values have equal hash codes', () {
      expect(Progress(0.5).hashCode, Progress(0.5).hashCode);
    });

    test('converts to string', () {
      expect(Progress(0.5).toString(), 'Progress(0.5)');
    });
  });

  group('NodeId', () {
    test('rejects empty value', () {
      expect(() => NodeId(''), throwsArgumentError);
    });

    test('rejects whitespace-only value', () {
      expect(() => NodeId('   '), throwsArgumentError);
    });

    test('preserves supplied value', () {
      final id = NodeId('task-123');

      expect(id.value, 'task-123');
      expect(id.toString(), 'task-123');
    });

    test('generates unique IDs', () {
      final first = NodeId.generate();
      final second = NodeId.generate();

      expect(first, isNot(second));
      expect(first.value, isNotEmpty);
      expect(second.value, isNotEmpty);
    });

    test('supports value equality', () {
      expect(NodeId('task-123'), NodeId('task-123'));
      expect(NodeId('task-123'), isNot(NodeId('task-456')));
    });

    test('supports identity equality', () {
      final id = NodeId('task-123');

      expect(id == id, isTrue);
    });

    test('equal IDs have equal hash codes', () {
      expect(NodeId('task-123').hashCode, NodeId('task-123').hashCode);
    });

    test('throws when value is empty', () {
      expect(() => NodeId(''), throwsArgumentError);
    });
  });
}
