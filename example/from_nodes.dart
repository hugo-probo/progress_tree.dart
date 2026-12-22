import 'package:progress_tree/progress_tree.dart';

void main() {
  // Simulate previously saved node data.
  final savedNodes = <ProgressNodeData<String>>[
    // Root.
    ProgressBranchData<String>(
      id: NodeId('root'),
      parentId: null,
      label: 'Software Installation',
      weight: 1.0,
      mode: ProgressMode.parallel,
    ),

    // Step 1: Prepare the environment.
    ProgressBranchData<String>(
      id: NodeId('preparation'),
      parentId: NodeId('root'),
      label: 'Prepare Environment',
      weight: 1.0,
      mode: ProgressMode.sequential,
    ),

    ProgressLeafData<String>(
      id: NodeId('requirements'),
      parentId: NodeId('preparation'),
      value: 'Check system requirements',
      weight: 1.0,
      progress: Progress.complete,
    ),
    ProgressLeafData<String>(
      id: NodeId('dependencies'),
      parentId: NodeId('preparation'),
      value: 'Install dependencies',
      weight: 1.0,
      progress: Progress.complete,
    ),
    ProgressLeafData<String>(
      id: NodeId('environment'),
      parentId: NodeId('preparation'),
      value: 'Configure environment',
      weight: 1.0,
      progress: Progress.complete,
    ),

    // Step 2: Install the software.
    ProgressBranchData<String>(
      id: NodeId('installation'),
      parentId: NodeId('root'),
      label: 'Install Software',
      weight: 1.0,
      mode: ProgressMode.parallel,
    ),

    ProgressLeafData<String>(
      id: NodeId('download'),
      parentId: NodeId('installation'),
      value: 'Download package',
      weight: 1.0,
      progress: Progress.complete,
    ),
    ProgressLeafData<String>(
      id: NodeId('extract'),
      parentId: NodeId('installation'),
      value: 'Extract files',
      weight: 1.0,
      progress: Progress(0.5),
    ),
    ProgressLeafData<String>(
      id: NodeId('configure'),
      parentId: NodeId('installation'),
      value: 'Configure installation',
      weight: 1.0,
      progress: Progress.zero,
    ),

    // Step 3: Verify the installation.
    ProgressBranchData<String>(
      id: NodeId('verification'),
      parentId: NodeId('root'),
      label: 'Verify Installation',
      weight: 1.0,
      mode: ProgressMode.sequential,
    ),

    ProgressLeafData<String>(
      id: NodeId('verification-tests'),
      parentId: NodeId('verification'),
      value: 'Run verification tests',
      weight: 1.0,
      progress: Progress.zero,
    ),
  ];

  // Reconstruct the tree from the saved node data.
  final tree = ProgressTree<String>.fromNodes(nodes: savedNodes);

  // Retrieve aggregate progress.
  final root = tree.getNode(tree.rootId);

  print('Task: Software Installation');
  print('Prepare progress: ${tree.getNode(NodeId('preparation')).progress}');
  print(
    'Installation progress: ${tree.getNode(NodeId('installation')).progress}',
  );
  print('Overall progress: ${root.progress}');
}

// Expected hierarchy:
//
// Software Installation (Progress(0.5))
// |-- Prepare Environment (Progress(1.0))
// |   |-- Check system requirements (Progress(1.0))
// |   |-- Install dependencies (Progress(1.0))
// |   |-- Configure environment (Progress(1.0))
// |
// |-- Install Software (Progress(0.5))
// |   |-- Download package (Progress(1.0))
// |   |-- Extract files (Progress(0.5))
// |   |-- Configure installation (Progress(0.0))
// |
// |-- Verify Installation (Progress(0.0))
//     |-- Run verification tests (Progress(0.0))
