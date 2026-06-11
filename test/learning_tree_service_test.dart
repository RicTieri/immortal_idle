import 'package:flutter_test/flutter_test.dart';
import 'package:immortal_idle/data/learning_tree_content.dart';
import 'package:immortal_idle/services/learning_tree_service.dart';
import 'package:immortal_idle/models/learning_tree_node.dart';

void main() {
  group('LearningTreeService', () {
    test('sblocca i nodi root senza prerequisiti', () {
      const service = LearningTreeService(learningTreeNodes);
      final node = service.nodesForPath('knowledge').first;

      expect(
        service.statusFor(node, completedNodeIds: <String>{}, availableXp: 0),
        LearningTreeNodeStatus.available,
      );
    });

    test('blocca i nodi con prerequisiti incompleti', () {
      const service = LearningTreeService(learningTreeNodes);
      final node = learningTreeNodes.firstWhere(
        (node) => node.id == 'knowledge_causes',
      );

      expect(
        service.statusFor(node, completedNodeIds: <String>{}, availableXp: 100),
        LearningTreeNodeStatus.locked,
      );
    });

    test('calcola il progresso per via', () {
      const service = LearningTreeService(learningTreeNodes);

      expect(
        service.completionRatioForPath('self', <String>{
          'self_attention',
          'self_reflection',
        }),
        closeTo(2 / 3, .0001),
      );
    });
  });
}
