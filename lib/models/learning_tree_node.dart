enum LearningTreeNodeStatus { locked, available, completed }

class LearningTreeNode {
  const LearningTreeNode({
    required this.id,
    required this.pathId,
    required this.title,
    required this.description,
    required this.tier,
    required this.xpCost,
    this.prerequisiteIds = const <String>[],
  });

  final String id;
  final String pathId;
  final String title;
  final String description;
  final int tier;
  final int xpCost;
  final List<String> prerequisiteIds;

  bool get isRoot => prerequisiteIds.isEmpty;
}
