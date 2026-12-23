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

  final documents = tree.addBranch(parentId: tree.rootId, label: 'Documents');

  final images = tree.addBranch(parentId: tree.rootId, label: 'Images');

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
