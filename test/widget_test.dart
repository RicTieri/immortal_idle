import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:immortal_idle/main.dart';
import 'package:immortal_idle/models/game_state.dart';
import 'package:immortal_idle/services/save_service.dart';
import 'package:immortal_idle/widgets/cosmic_reference_particle_wallpaper.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('mostra la home visuale della Via', (tester) async {
    await tester.pumpWidget(
      ImmortalIdleApp(saveService: _MemorySaveService(), startLoop: false),
    );
    await tester.pump();

    expect(find.byType(CosmicReferenceParticleWallpaper), findsOneWidget);
    expect(find.byKey(const Key('qiProgress')), findsOneWidget);
    expect(find.byKey(const Key('meditateButton')), findsOneWidget);
    expect(find.byKey(const Key('refineButton')), findsOneWidget);
    expect(find.byKey(const Key('thresholdButton')), findsOneWidget);
    expect(find.byKey(const Key('questsButton')), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(CosmicReferenceParticleWallpaper), findsOneWidget);
  });

  testWidgets('medita e apre le funzionalita di raffinamento', (tester) async {
    await tester.pumpWidget(
      ImmortalIdleApp(saveService: _MemorySaveService(), startLoop: false),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('meditateButton')));
    await tester.pump();
    final qiProgress = tester.widget<CircularProgressIndicator>(
      find.byKey(const Key('qiProgress')),
    );
    expect(qiProgress.value, closeTo(.025, .0001));

    await tester.tap(find.byKey(const Key('refineButton')));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const Key('selectedPage_0')), findsOneWidget);
    expect(find.byKey(const Key('wuWeiButton')), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);

    await tester.tap(find.byKey(const Key('meditateButton')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('selectedPage_1')), findsOneWidget);
  });

  testWidgets('apre la schermata di breakthrough dalla home', (tester) async {
    await tester.pumpWidget(
      ImmortalIdleApp(saveService: _MemorySaveService(), startLoop: false),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('thresholdButton')));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const Key('selectedPage_2')), findsOneWidget);
    expect(find.byKey(const Key('breakthroughPage')), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('apre le Vie giornaliere', (tester) async {
    await tester.pumpWidget(
      ImmortalIdleApp(saveService: _MemorySaveService(), startLoop: false),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('questsButton')));
    await tester.pump(const Duration(milliseconds: 1000));

    expect(find.byKey(const Key('questsPage')), findsOneWidget);
    expect(find.byKey(const Key('selectedPage_3')), findsOneWidget);
  });
}

class _MemorySaveService implements SaveService {
  GameState? state;

  @override
  Future<GameState?> load() async => state;

  @override
  Future<void> save(GameState state) async {
    this.state = GameState.fromJson(state.toJson());
  }
}
