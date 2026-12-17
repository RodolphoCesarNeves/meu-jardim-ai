import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:meu_jardim_ai/features/plants/data/plant_store.dart';
import 'package:meu_jardim_ai/features/plants/domain/plant.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Plant makePlant(String id, String name) => Plant(
    id: id,
    name: name,
    scientificName: 'Espécie teste',
    health: 80,
    location: 'Quintal',
    nextTask: 'Inspecionar',
    overdueDays: 0,
  );

  test('loads initial plants and persists a new plant', () async {
    final store = PlantStore();
    await store.load();
    expect(store.plants, isNotEmpty);
    await store.add(makePlant('test-plant', 'Manjericão'));
    expect(store.plants.first.name, 'Manjericão');
    final reloaded = PlantStore();
    await reloaded.load();
    expect(reloaded.plants.any((plant) => plant.id == 'test-plant'), isTrue);
  });

  test('updates and removes plants', () async {
    final store = PlantStore();
    await store.load();
    await store.add(makePlant('editable', 'Alecrim'));
    await store.update(makePlant('editable', 'Alecrim atualizado'));
    expect(store.plants.first.name, 'Alecrim atualizado');
    await store.remove('editable');
    expect(store.plants.any((plant) => plant.id == 'editable'), isFalse);
  });

  test('JSON round trip preserves cultivation metadata', () {
    final plant = makePlant('roundtrip', 'Jiboia').copyWith(
      environment: PlantEnvironment.indoor,
      method: GrowingMethod.semiHydroponic,
      potSize: '20 cm',
      potType: 'Plástico',
      substrates: ['Fibra de coco'],
    );
    final restored = Plant.fromJson(plant.toJson());
    expect(restored.name, plant.name);
    expect(restored.environment, PlantEnvironment.indoor);
    expect(restored.method, GrowingMethod.semiHydroponic);
    expect(restored.substrates, ['Fibra de coco']);
  });
}
