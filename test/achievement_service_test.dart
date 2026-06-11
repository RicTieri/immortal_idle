import 'package:flutter_test/flutter_test.dart';
import 'package:immortal_idle/services/achievement_service.dart';
import 'package:immortal_idle/services/learning_content_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('calcola achievement di modulo da catalogo e nodi completati', () async {
    final repository = LearningContentRepository();
    final catalog = await repository.loadCatalog();
    final nodes = await repository.loadNodes();
    final limitsNodeIds = nodes
        .where((node) => node.moduleId == 'limits')
        .map((node) => node.id)
        .toSet();

    final achievements = const AchievementService().moduleAchievements(
      catalog: catalog,
      nodes: nodes,
      completedNodeIds: limitsNodeIds,
      appPathId: 'knowledge',
    );
    final limits = achievements.firstWhere(
      (achievement) => achievement.moduleId == 'limits',
    );

    expect(limits.title, 'Dominio dei Limiti');
    expect(limits.totalNodes, limitsNodeIds.length);
    expect(limits.completedNodes, limits.totalNodes);
    expect(limits.totalRewardValue, greaterThan(0));
    expect(limits.unlocked, isTrue);
  });
}
