import 'package:progress_tree/progress_tree.dart';

void main() {
  // Create a tree for tracking software installation.
  final tree = ProgressTree<String>(rootLabel: 'Software Installation');

  // Step 1: Prepare the environment.
  final preparation = tree.addBranch(
    parentId: tree.rootId,
    label: 'Prepare Environment',
    mode: ProgressMode.sequential,
  );

  for (final task in [
    'Check system requirements',
    'Install dependencies',
    'Configure environment',
  ]) {
    tree.addLeaf(
      parentId: preparation,
      value: task,
      progress: Progress.complete,
    );
  }

  // Step 2: Install the software.
  final installation = tree.addBranch(
    parentId: tree.rootId,
    label: 'Install Software',
    mode: ProgressMode.parallel,
  );

  // Retain leaf IDs so their progress can be updated.
  final download = tree.addLeaf(
    parentId: installation,
    value: 'Download package',
  );

  final extract = tree.addLeaf(parentId: installation, value: 'Extract files');

  final configure = tree.addLeaf(
    parentId: installation,
    value: 'Configure installation',
  );

  // Step 3: Verify the installation.
  final verification = tree.addBranch(
    parentId: tree.rootId,
    label: 'Verify Installation',
  );

  tree.addLeaf(parentId: verification, value: 'Run verification tests');

  // Update individual leaf progress.
  tree.updateProgress(
    download,
    Progress.complete,
  ); // equals with Progress (1.0)
  tree.updateProgress(extract, Progress(0.5));
  tree.updateProgress(configure, Progress.zero);

  // Retrieve aggregate progress.
  final root = tree.getNode(tree.rootId);

  print('Task: Software Installation');
  print('Prepare progress: ${tree.getNode(preparation).progress}');
  print('Installation progress: ${tree.getNode(installation).progress}');
  print('Overall progress: ${root.progress}');

  // Expected structure:
  //
  // Software Installation (Progress(0.16666666666666666))
  // |-- Prepare Environment (Progress(0.0))
  // |   |-- Check system requirements (Progress(0.0))
  // |   |-- Install dependencies (Progress(0.0))
  // |   |-- Configure environment (Progress(0.0))
  // |
  // |-- Install Software (Progress(0.5))
  // |   |-- Download package (Progress(1.0))
  // |   |-- Extract files (Progress(0.5))
  // |   |-- Configure installation (Progress(0.0))
  // |
  // |-- Verify Installation (Progress(0.0))
  //     |-- Run verification tests (Progress(0.0))
}
