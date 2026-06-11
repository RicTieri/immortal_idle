import 'package:flutter_test/flutter_test.dart';
import 'package:immortal_idle/services/editorial_content_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'carica i nodi editoriali esportati come quest per tutte le vie',
    () async {
      final repository = EditorialContentRepository();

      final quests = await repository.loadQuests();
      final countsByPath = <String, int>{};
      for (final quest in quests) {
        countsByPath.update(
          quest.pathId,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }

      expect(quests, hasLength(16));
      expect(countsByPath['knowledge'], 8);
      expect(countsByPath['world'], 4);
      expect(countsByPath['self'], 4);
    },
  );
}
