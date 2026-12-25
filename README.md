# Progress Tree

**ProgressTree** is a lightweight, UI-independent Dart library for modeling hierarchical progression through sequential and parallel structures. It provides a simple API for managing nested branches and leaves, tracking individual progress, and automatically calculating aggregate progress.

## Features

- **Mutable hierarchical structure** – Dynamically create, modify, and organize nested branches and leaves.
- **Progress tracking** – Assign and update individual leaf progress.
- **Sequential mode** – Manage child nodes in order, controlling their availability and how their progress contributes to the parent.
- **Parallel mode** – Allow child nodes to progress independently and aggregate their progress into the parent.
- **Weighted progress** – Assign different weights to nodes.
- **Progress aggregation** – Automatically calculate progress throughout the tree.
- **Dynamic operations** – Add, remove, move, and update nodes.
- **Node data conversion** – Export tree structures into node data and reconstruct trees from existing node data, supporting external serialization and persistence.
- **Generic leaf values** – Attach application-specific data to leaf nodes, allowing progress tracking to be associated with your own objects without requiring a separate lookup.

## Installation

Add `progress_tree` to your `pubspec.yaml`:

```yaml
dependencies:
  progress_tree: ^1.2.0
```

Or run:

```bash
dart pub add progress_tree
```

## Quick Start

Create a progress tree and organize structures into branches and leaves.

```dart
import 'package:progress_tree/progress_tree.dart';

class DownloadTask {
  final String url;
  final String filename;
  final String destination;
  final int expectedBytes;

  const DownloadTask({
    required this.url,
    required this.filename,
    required this.destination,
    required this.expectedBytes,
  });
}

void main() {
  // 1. Create a download tree.
  final tree = ProgressTree<DownloadTask>(
    rootLabel: 'Downloads',
    rootMode: ProgressMode.parallel,
  );

  final documents = tree.addBranch(
    parentId: tree.rootId,
    label: 'Documents',
  );

  final images = tree.addBranch(
    parentId: tree.rootId,
    label: 'Images',
  );

  // 2. Add downloads.
  final report = tree.addLeaf(
    parentId: documents,
    value: const DownloadTask(
      url: 'https://example.com/report.pdf',
      filename: 'report.pdf',
      destination: '/downloads/documents',
      expectedBytes: 5000000,
    ),
  );

  final photo = tree.addLeaf(
    parentId: images,
    value: const DownloadTask(
      url: 'https://example.com/photo.jpg',
      filename: 'photo.jpg',
      destination: '/downloads/images',
      expectedBytes: 2000000,
    ),
  );

  // 3. Update download progress.
  tree.updateProgress(report, Progress(0.6));
  tree.updateProgress(photo, Progress(0.3));

  print('Overall progress: ${tree.overallProgress}');

  // 4. Export the tree into node data.
  final nodes = tree.toNodes();

  // 5. Convert the exported nodes into your preferred data format
  // (e.g. JSON, YAML, or a database representation).
  // DownloadTask values can be converted into corresponding
  // representations using your own serialization logic.

  // 6. Reconstruct ProgressNodeData<DownloadTask> objects
  // from the stored data using your own deserialization logic.
  final restoredNodes = nodes;

  // 7. Restore the tree.
  final restoredTree = ProgressTree<DownloadTask>.fromNodes(
    nodes: restoredNodes,
  );

  print('Restored progress: ${restoredTree.overallProgress}');
}
```

## Core Concepts

### Progress Tree

`ProgressTree<T>` is the main entry point for managing a hierarchical progress structure.

The tree contains a root branch, which can contain other branches and leaves.

### Branch

A branch organizes child nodes and defines how their progress is aggregated.

Branches support two progress modes:

- **Sequential** – Progress follows the order of child nodes.
- **Parallel** – Progress is aggregated across child nodes.

Branches can contain other branches and leaves.

### Leaf

A leaf represents an individual item being tracked.

Each leaf contains:

- A generic value (`T`).
- A progress value.
- A weight used for progress calculation.

### Progress

`Progress` represents progress between `0.0` and `1.0`.

```dart
Progress.zero;
Progress(0.5);
Progress.complete;
```

## Managing Nodes

### Add a Branch

```dart
final branch = tree.addBranch(
  parentId: tree.rootId,
  label: 'Preparation',
  mode: ProgressMode.sequential,
);
```

### Add a Leaf

```dart
final leaf = tree.addLeaf(
  parentId: branch,
  value: 'Prepare environment',
);
```

### Update Progress

```dart
tree.updateProgress(leaf, Progress(0.5));
```

### Update Weight

```dart
tree.updateWeight(leaf, 2.0);
```

### Update Branch Mode

```dart
tree.updateMode(branch, ProgressMode.parallel);
```

### Update Leaf Value

```dart
tree.updateValue(leaf, 'Configure environment');
```

### Remove a Node

```dart
tree.remove(leaf);
```

### Reset Progress

```dart
tree.resetProgress();
```

## Loading Existing Nodes

You can reconstruct a progress tree from existing node data using `ProgressTree.fromNodes()`.

This is useful when restoring a previously saved tree.

```dart
final savedNodes = <ProgressNodeData<String>>[
  ProgressBranchData<String>(
    id: NodeId('root'),
    parentId: null,
    label: 'Project',
    weight: 1.0,
    mode: ProgressMode.parallel,
  ),
  ProgressLeafData<String>(
    id: NodeId('task-1'),
    parentId: NodeId('root'),
    value: 'Complete documentation',
    weight: 1.0,
    progress: Progress(0.5),
  ),
];

final tree = ProgressTree<String>.fromNodes(
  nodes: savedNodes,
);
```

## Progress Calculation

Progress is calculated recursively throughout the hierarchy, from leaves to the root.

Each leaf maintains its own progress, while each branch derives its progress from its children.

The root branch represents the overall progress of the tree.

### Weighted Progress Formula

Each branch calculates its progress using the weighted average of its children:

```text
P = Σ(wᵢ × pᵢ) / Σ(wᵢ)
```

Where:

- `P` = calculated branch progress.
- `n` = number of child nodes.
- `wᵢ` = weight of child `i`.
- `pᵢ` = progress of child `i`.

### Sequential and Parallel Modes

Both modes use the same weighted progress formula but differ in child-node availability:

- **Sequential mode** – Children become available in order as preceding children are completed.
- **Parallel mode** – Children can progress independently.

### Special Cases

- Default node weight is `1.0`.
- Empty branches have `0.0` progress.
- Zero-weight children are excluded from the calculation.
- If all children have zero weight, progress is `0.0`.

## Roadmap

### 2.0.0

- Configurable zero-weight fallback strategies.
- Tree-level default aggregation strategy.
- Per-branch aggregation strategy overrides.

## API Documentation

For detailed API documentation, see the [API reference](https://pub.dev/documentation/progress_tree/latest/).

## License

This project is licensed under the [MIT License](LICENSE)
