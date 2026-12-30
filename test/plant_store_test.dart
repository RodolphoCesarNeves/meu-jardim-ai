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
      isFruitBearing: true,
      fruitingMonths: [3, 4],
      harvestMonths: [6, 7],
    );
    final restored = Plant.fromJson(plant.toJson());
    expect(restored.name, plant.name);
    expect(restored.environment, PlantEnvironment.indoor);
    expect(restored.method, GrowingMethod.semiHydroponic);
    expect(restored.substrates, ['Fibra de coco']);
    expect(restored.isFruitBearing, isTrue);
    expect(restored.fruitingMonths, [3, 4]);
    expect(restored.harvestMonths, [6, 7]);
  });

  test('persists photo collection and recurring care tasks', () async {
    final store = PlantStore();
    await store.load();
    final task = PlantCareTask(
      id: 'water-1',
      title: 'Regar',
      intervalDays: 5,
      nextDueAt: DateTime(2026, 12, 23),
      lastCompletedAt: DateTime(2026, 12, 18),
    );
    final plant = makePlant('plant-with-care', 'Jiboia').copyWith(
      imagePath: '/photos/cover.jpg',
      photos: ['/photos/cover.jpg', '/photos/follow-up.jpg'],
      careTasks: [task],
    );
    await store.add(plant);

    final reloaded = PlantStore();
    await reloaded.load();
    final restored = reloaded.plants.firstWhere((item) => item.id == 'plant-with-care');
    expect(restored.imagePath, '/photos/cover.jpg');
    expect(restored.allPhotos, ['/photos/cover.jpg', '/photos/follow-up.jpg']);
    expect(restored.careTasks.single.intervalDays, 5);
    expect(restored.careTasks.single.nextDueAt, DateTime(2026, 12, 23));
    expect(restored.careTasks.single.lastCompletedAt, DateTime(2026, 12, 18));
  });

  test('completing a recurring care task schedules the next interval', () {
    final completedAt = DateTime(2026, 12, 18, 10);
    final task = PlantCareTask(
      id: 'inspect-1',
      title: 'Inspecionar folhas',
      intervalDays: 14,
      nextDueAt: DateTime(2026, 12, 1),
    ).complete(completedAt);

    expect(task.lastCompletedAt, completedAt);
    expect(task.nextDueAt, DateTime(2027, 1, 1, 10));
    expect(task.intervalDays, 14);
  });

  test('care completion can be undone and restores the previous due date', () {
    final originalDue = DateTime(2026, 12, 20);
    final task = PlantCareTask(
      id: 'reversible',
      title: 'Regar',
      intervalDays: 5,
      nextDueAt: originalDue,
    );
    final completed = task.complete(DateTime(2026, 12, 18));
    expect(completed.isCompleted, isTrue);
    expect(completed.previousDueAt, originalDue);
    expect(completed.nextDueAt, DateTime(2026, 12, 23));

    final reopened = completed.reopen();
    expect(reopened.isCompleted, isFalse);
    expect(reopened.lastCompletedAt, isNull);
    expect(reopened.nextDueAt, originalDue);
    expect(reopened.previousDueAt, isNull);
  });

  test('one-time care task does not create another due date after completion', () {
    final planned = DateTime(2026, 12, 20);
    final task = PlantCareTask(
      id: 'one-time',
      title: 'Inspecionar folhas',
      intervalDays: 7,
      nextDueAt: planned,
      plannedStartAt: planned,
      isRecurring: false,
    );
    final completed = task.complete(DateTime(2026, 12, 18));
    expect(completed.isCompleted, isTrue);
    expect(completed.nextDueAt, planned);
    expect(completed.isOverdue, isFalse);
  });

  test('legacy plant JSON remains readable without photo and care fields', () {
    final restored = Plant.fromJson({
      'id': 'legacy', 'name': 'Samambaia', 'health': 70,
      'location': 'Varanda', 'nextTask': 'Regar', 'overdueDays': 2,
    });
    expect(restored.photos, isEmpty);
    expect(restored.careTasks, isEmpty);
    expect(restored.allPhotos, isEmpty);
    expect(restored.isFruitBearing, isFalse);
    expect(restored.fruitingMonths, isEmpty);
    expect(restored.harvestMonths, isEmpty);
  });

  test('backup restores plants, deletion tombstones and analysis history', () async {
    final store = PlantStore();
    await store.load();
    await store.add(makePlant('backup-plant', 'Costela-de-adão'));
    await store.remove('deleted-plant-id');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('plant_analysis_history.backup-plant', '[{"commonName":"Costela","healthScore":90}]');
    await prefs.setString('meu_jardim_ai.profile.name', 'Jardineiro');
    await prefs.setBool('meu_jardim_ai.notifications.care', false);

    final backup = await store.createBackup();
    expect(backup['schemaVersion'], 1);
    expect(backup['deletedPlantIds'], contains('deleted-plant-id'));

    SharedPreferences.setMockInitialValues({});
    final restoredStore = PlantStore();
    await restoredStore.restoreBackup(backup);
    expect(restoredStore.plants.any((plant) => plant.id == 'backup-plant'), isTrue);
    expect(restoredStore.deletedPlantIds, contains('deleted-plant-id'));
    final restoredPrefs = await SharedPreferences.getInstance();
    expect(restoredPrefs.getString('plant_analysis_history.backup-plant'), isNotNull);
    expect(restoredPrefs.getString('meu_jardim_ai.profile.name'), 'Jardineiro');
    expect(restoredPrefs.getBool('meu_jardim_ai.notifications.care'), isFalse);
  });

  test('backup rejects unsupported format without changing current plants', () async {
    final store = PlantStore();
    await store.load();
    final before = store.plants.map((plant) => plant.id).toList();
    expect(
      store.restoreBackup({'format': 'unknown', 'schemaVersion': 99}),
      throwsFormatException,
    );
    expect(store.plants.map((plant) => plant.id).toList(), before);
  });

}
