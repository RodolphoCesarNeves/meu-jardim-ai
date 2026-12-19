import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:meu_jardim_ai/features/dashboard/presentation/plant_archive_page.dart';
import 'package:meu_jardim_ai/features/plants/data/plant_providers.dart';
import 'package:meu_jardim_ai/features/plants/data/plant_store.dart';
import 'package:meu_jardim_ai/features/plants/domain/plant.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Plant makePlant() => Plant(
    id: 'trash-ui-plant',
    name: 'Orquídea',
    scientificName: 'Phalaenopsis',
    health: 90,
    location: 'Varanda',
    nextTask: 'Regar',
    overdueDays: 0,
  );

  testWidgets('shows deleted plants and restores them from the trash', (tester) async {
    final store = PlantStore();
    await store.load();
    await store.add(makePlant());
    await store.remove('trash-ui-plant');

    await tester.pumpWidget(ProviderScope(
      overrides: [plantStoreProvider.overrideWith((ref) => store)],
      child: const MaterialApp(home: PlantArchivePage()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Lixeira (1)'), findsOneWidget);
    await tester.tap(find.text('Lixeira (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Orquídea'), findsOneWidget);
    expect(find.textContaining('cuidados'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restaurar'));
    await tester.pumpAndSettle();

    expect(store.trashedPlants, isEmpty);
    expect(store.plants.any((plant) => plant.id == 'trash-ui-plant'), isTrue);
    expect(find.text('Lixeira (0)'), findsOneWidget);
    expect(find.text('Orquídea restaurada ao jardim.'), findsOneWidget);
  });

  testWidgets('permanent deletion requires confirmation', (tester) async {
    final store = PlantStore();
    await store.load();
    await store.add(makePlant());
    await store.remove('trash-ui-plant');

    await tester.pumpWidget(ProviderScope(
      overrides: [plantStoreProvider.overrideWith((ref) => store)],
      child: const MaterialApp(home: PlantArchivePage()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lixeira (1)'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir permanentemente'));
    await tester.pumpAndSettle();
    expect(find.text('Excluir permanentemente?'), findsOneWidget);
    expect(store.trashedPlants, hasLength(1));

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(store.trashedPlants, hasLength(1));

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir permanentemente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir').last);
    await tester.pumpAndSettle();

    expect(store.trashedPlants, isEmpty);
    expect(store.deletedPlantIds, contains('trash-ui-plant'));
  });
}
