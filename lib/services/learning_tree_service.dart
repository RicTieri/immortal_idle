import '../models/learning_tree_node.dart';

class LearningTreeService {
  const LearningTreeService(this.nodes);

  final List<LearningTreeNode> nodes;

  List<LearningTreeNode> nodesForPath(String pathId) {
    final filtered = nodes.where((node) => node.pathId == pathId).toList();
    filtered.sort((a, b) {
      final tierOrder = a.tier.compareTo(b.tier);
      return tierOrder == 0 ? a.title.compareTo(b.title) : tierOrder;
    });
    return filtered;
  }

  LearningTreeNodeStatus statusFor(
    LearningTreeNode node, {
    required Set<String> completedNodeIds,
    required int availableXp,
  }) {
    if (completedNodeIds.contains(node.id)) {
      return LearningTreeNodeStatus.completed;
    }
    final prerequisitesMet = node.prerequisiteIds.every(
      completedNodeIds.contains,
    );
    if (prerequisitesMet && availableXp >= node.xpCost) {
      return LearningTreeNodeStatus.available;
    }
    return LearningTreeNodeStatus.locked;
  }

  bool canComplete(
    LearningTreeNode node, {
    required Set<String> completedNodeIds,
    required int availableXp,
  }) {
    return statusFor(
          node,
          completedNodeIds: completedNodeIds,
          availableXp: availableXp,
        ) ==
        LearningTreeNodeStatus.available;
  }

  int completedCountForPath(String pathId, Set<String> completedNodeIds) {
    return nodesForPath(
      pathId,
    ).where((node) => completedNodeIds.contains(node.id)).length;
  }

  double completionRatioForPath(String pathId, Set<String> completedNodeIds) {
    final pathNodes = nodesForPath(pathId);
    if (pathNodes.isEmpty) {
      return 0;
    }
    return completedCountForPath(pathId, completedNodeIds) / pathNodes.length;
  }
}
