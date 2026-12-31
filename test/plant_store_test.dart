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

  group('adiamento de cuidados', () {
    final today = DateTime(2026, 12, 19, 16);

    PlantCareTask taskDue(DateTime due) => PlantCareTask(
      id: 'postpone-test',
      title: 'Rega',
      intervalDays: 7,
      nextDueAt: due,
      isRecurring: true,
    );

    test('adiar cuidado que vence hoje conta a partir de hoje', () {
      final task = taskDue(DateTime(2026, 12, 19)).postpone(
        const Duration(days: 1),
        from: today,
      );
      expect(task.nextDueAt, DateTime(2026, 12, 20));
    });

    test('adiar cuidado atrasado por um dia agenda para amanhã', () {
      final task = taskDue(DateTime(2026, 12, 19)).postpone(
        const Duration(days: 1),
        from: DateTime(2026, 12, 20, 9),
      );
      expect(task.nextDueAt, DateTime(2026, 12, 21));
    });

    test('adiar cuidado atrasado por três dias conta a partir de hoje', () {
      final task = taskDue(DateTime(2026, 12, 19)).postpone(
        const Duration(days: 3),
        from: DateTime(2026, 12, 20),
      );
      expect(task.nextDueAt, DateTime(2026, 12, 23));
    });

    test('adiar cuidado futuro soma o intervalo à data já agendada', () {
      final task = taskDue(DateTime(2026, 12, 26)).postpone(
        const Duration(days: 3),
        from: today,
      );
      expect(task.nextDueAt, DateTime(2026, 12, 29));
    });
  });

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

  test('fruiting calendar survives JSON and backup round trips', () async {
    final plant = makePlant('fruiting', 'Mangueira').copyWith(
      isFruitBearing: true,
      fruitingMonths: [8, 9, 8, 13, 0],
      harvestMonths: [12, 1, 12],
    );
    final restored = Plant.fromJson(plant.toJson());
    expect(restored.isFruitBearing, isTrue);
    expect(restored.fruitingMonths, [8, 9]);
    expect(restored.harvestMonths, [1, 12]);

    final store = PlantStore();
    await store.load();
    await store.add(plant);
    final backup = await store.createBackup();
    SharedPreferences.setMockInitialValues({});
    final restoredStore = PlantStore();
    await restoredStore.restoreBackup(backup);
    final backedUpPlant = restoredStore.plants.singleWhere((item) => item.id == 'fruiting');
    expect(backedUpPlant.isFruitBearing, isTrue);
    expect(backedUpPlant.fruitingMonths, [8, 9]);
    expect(backedUpPlant.harvestMonths, [1, 12]);
  });

  test('legacy plant JSON defaults to non-fruit-bearing', () {
    final restored = Plant.fromJson({
      'id': 'legacy-fruit', 'name': 'Samambaia', 'health': 70,
      'location': 'Varanda', 'nextTask': 'Regar', 'overdueDays': 0,
    });
    expect(restored.isFruitBearing, isFalse);
    expect(restored.fruitingMonths, isEmpty);
    expect(restored.harvestMonths, isEmpty);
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
    expect(task.isCompleted, isFalse);
    expect(task.nextDueAt, DateTime(2027, 1, 1));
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
    expect(completed.isCompleted, isFalse);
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

  test('one-time care completion is permanent and keeps its original planned date', () {
    final planned = DateTime(2026, 12, 20);
    final completedAt = DateTime(2026, 12, 19, 11);
    final task = PlantCareTask(
      id: 'one-time-complete',
      title: 'Limpeza pontual',
      intervalDays: 7,
      nextDueAt: planned,
      isRecurring: false,
    ).complete(completedAt);

    expect(task.isCompleted, isTrue);
    expect(task.nextDueAt, planned);
    expect(task.lastCompletedAt, completedAt);
    expect(task.isOverdue, isFalse);
  });

  test('legacy plant JSON remains readable without photo and care fields', () {
    final restored = Plant.fromJson({
      'id': 'legacy', 'name': 'Samambaia', 'health': 70,
      'location': 'Varanda', 'nextTask': 'Regar', 'overdueDays': 2,
    });
    expect(restored.photos, isEmpty);
    expect(restored.careTasks, isEmpty);
    expect(restored.allPhotos, isEmpty);
  });

  test('backup restores plants, deletion tombstones and analysis history', () async {
    final store = PlantStore();
    await store.load();
    await store.add(makePlant('backup-plant', 'Costela-de-adão'));
    await store.add(makePlant('deleted-plant-id', 'Planta removida'));
    await store.remove('deleted-plant-id');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('plant_analysis_history.backup-plant', '[{"commonName":"Costela","healthScore":90}]');
    await prefs.setString('meu_jardim_ai.profile.name', 'Jardineiro');
    await prefs.setBool('meu_jardim_ai.notifications.care', false);

    final backup = await store.createBackup();
    expect(backup['schemaVersion'], 3);
    expect(backup['photoAssets'], isA<Map>());
    expect(backup['deletedPlantIds'], contains('deleted-plant-id'));
    expect(backup['deletedPlants'], isA<List>());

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

  test('data-only sync backup excludes photo paths and image assets', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = PlantStore(preferences: prefs);
    await store.load();
    await store.add(makePlant('sync-plant', 'Jiboia').copyWith(
      imagePath: '/private/photos/jiboia.jpg',
      photos: ['/private/photos/jiboia-2.jpg'],
    ));

    final backup = await store.createDataOnlyBackup();
    final plants = backup['plants'] as List<dynamic>;
    final plant = plants.cast<Map<String, dynamic>>().firstWhere((item) => item['id'] == 'sync-plant');

    expect(backup['syncMode'], 'data-only');
    expect(plant['imagePath'], isNull);
    expect(plant['photos'], isEmpty);
    expect(backup['photoAssets'], isEmpty);
  });

  test('merge applies newer remote data and preserves local photos for data-only backup', () async {
    final store = PlantStore();
    await store.load();
    await store.add(makePlant('merge-plant', 'Nome local').copyWith(
      imagePath: '/private/jiboia.jpg',
      photos: ['/private/jiboia-extra.jpg'],
    ));
    final remote = await store.createDataOnlyBackup();
    final remotePlants = (remote['plants'] as List).cast<Map<String, dynamic>>();
    remotePlants.firstWhere((item) => item['id'] == 'merge-plant')['name'] = 'Nome remoto mais novo';
    remote['exportedAt'] = DateTime.now().add(const Duration(days: 1)).toUtc().toIso8601String();

    final direction = await store.mergeBackup(remote);

    final plant = store.plants.firstWhere((item) => item.id == 'merge-plant');
    expect(direction, 'remote');
    expect(plant.name, 'Nome remoto mais novo');
    expect(plant.imagePath, '/private/jiboia.jpg');
    expect(plant.photos, ['/private/jiboia-extra.jpg']);
  });

  test('merge keeps newer local data for writing to remote backup', () async {
    final store = PlantStore();
    await store.load();
    await store.add(makePlant('local-newer', 'Nome atualizado no app'));
    final remote = await store.createDataOnlyBackup();
    remote['exportedAt'] = DateTime.now().subtract(const Duration(days: 1)).toUtc().toIso8601String();
    (remote['plants'] as List).cast<Map<String, dynamic>>()
        .firstWhere((item) => item['id'] == 'local-newer')['name'] = 'Nome antigo remoto';

    final direction = await store.mergeBackup(remote);

    expect(direction, 'local');
    expect(store.plants.firstWhere((item) => item.id == 'local-newer').name, 'Nome atualizado no app');
  });

  test('imported backup timestamp becomes sync baseline rather than a new local edit', () async {
    final store = PlantStore();
    await store.load();
    final backup = await store.createDataOnlyBackup();
    final importedAt = DateTime(2026, 12, 10, 12);
    backup['exportedAt'] = importedAt.toUtc().toIso8601String();

    await store.restoreBackup(backup);
    final prefs = await SharedPreferences.getInstance();

    expect(prefs.getInt(PlantStore.lastLocalMutationKey), importedAt.millisecondsSinceEpoch);
  });

  test('deleted plants are recoverable and remain recoverable after reload', () async {
    final store = PlantStore();
    await store.load();
    final plant = makePlant('trash-me', 'Orquídea').copyWith(
      diaryEntries: [PlantDiaryEntry(id: 'trash-diary', title: 'Rega', category: 'Rega', occurredAt: DateTime(2026, 12, 19))],
    );
    await store.add(plant);
    await store.remove(plant.id);
    expect(store.plants.any((item) => item.id == plant.id), isFalse);
    expect(store.trashedPlants.single.id, plant.id);
    final reloaded = PlantStore();
    await reloaded.load();
    expect(reloaded.trashedPlants.single.diaryEntries.single.id, 'trash-diary');
    await reloaded.restoreDeleted(plant.id);
    expect(reloaded.plants.any((item) => item.id == plant.id), isTrue);
    expect(reloaded.trashedPlants, isEmpty);
    expect(reloaded.deletedPlantIds, isNot(contains(plant.id)));
  });

  test('permanent deletion removes trash record but keeps tombstone', () async {
    final store = PlantStore();
    await store.load();
    await store.add(makePlant('purge-me', 'Cacto'));
    await store.remove('purge-me');
    await store.permanentlyDelete('purge-me');
    expect(store.trashedPlants, isEmpty);
    expect(store.deletedPlantIds, contains('purge-me'));
  });

  test('schema 3 backup preserves recoverable deleted plants', () async {
    final store = PlantStore();
    await store.load();
    await store.add(makePlant('backup-trash', 'Antúrio'));
    await store.remove('backup-trash');
    final backup = await store.createBackup();
    SharedPreferences.setMockInitialValues({});
    final restored = PlantStore();
    await restored.restoreBackup(backup);
    expect(restored.trashedPlants.single.name, 'Antúrio');
    await restored.restoreDeleted('backup-trash');
    expect(restored.plants.singleWhere((item) => item.id == 'backup-trash').name, 'Antúrio');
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


  test('care task pause, resume and postpone preserve schedule semantics', () {
    final due = DateTime(2026, 12, 20);
    final task = PlantCareTask(id: 'care-state', title: 'Regar', intervalDays: 7, nextDueAt: due);
    final paused = task.pause();
    expect(paused.isPaused, isTrue);
    expect(paused.nextDueAt, due);
    expect(paused.isOverdue, isFalse);
    final resumed = paused.resume();
    expect(resumed.isPaused, isFalse);
    expect(resumed.nextDueAt, due);
    final postponed = resumed.postpone(const Duration(days: 3), from: DateTime(2026, 12, 19));
    expect(postponed.nextDueAt, due.add(const Duration(days: 3)));
  });

  test('new care and diary fields round trip while legacy JSON remains compatible', () {
    final task = PlantCareTask(id: 'fertilize', title: 'Adubar', intervalDays: 30,
      nextDueAt: DateTime(2026, 12, 30), category: 'Adubação',
      customDetails: 'NPK equilibrado', isPaused: true);
    final entry = PlantDiaryEntry(id: 'diary-1', title: 'Adubar', category: 'Adubação',
      occurredAt: DateTime(2026, 12, 19), note: 'Dose reduzida');
    final plant = makePlant('diary-plant', 'Ficus').copyWith(careTasks: [task], diaryEntries: [entry]);
    final restored = Plant.fromJson(plant.toJson());
    expect(restored.careTasks.single.category, 'Adubação');
    expect(restored.careTasks.single.customDetails, 'NPK equilibrado');
    expect(restored.careTasks.single.isPaused, isTrue);
    expect(restored.diaryEntries.single.note, 'Dose reduzida');
  });

  test('archive and restore preserve plant identity and history', () async {
    final store = PlantStore();
    await store.load();
    final plant = makePlant('archive-me', 'Ficus').copyWith(
      diaryEntries: [PlantDiaryEntry(id: 'd1', title: 'Rega', category: 'Rega', occurredAt: DateTime(2026, 12, 19))],
    );
    await store.add(plant);
    await store.archive(plant.id);
    expect(store.plants.firstWhere((item) => item.id == plant.id).isArchived, isTrue);
    await store.restoreArchived(plant.id);
    final restored = store.plants.firstWhere((item) => item.id == plant.id);
    expect(restored.isArchived, isFalse);
    expect(restored.diaryEntries, hasLength(1));
  });

  test('split plant creates an independent copy with suffix 2', () async {
    final store = PlantStore();
    await store.load();
    final plant = makePlant('split-me', 'Gravetinho').copyWith(
      isFruitBearing: true,
      fruitingMonths: [8, 9],
      harvestMonths: [12, 1],
    );
    await store.add(plant);
    final copy = await store.splitPlant(plant.id);
    expect(copy.name, 'Gravetinho 2');
    expect(copy.id, isNot(plant.id));
    expect(store.plants.where((item) => item.name.startsWith('Gravetinho')), hasLength(2));
    expect(copy.isFruitBearing, isTrue);
    expect(copy.fruitingMonths, [8, 9]);
    expect(copy.harvestMonths, [1, 12]);
  });


  test('version 1 backups remain restorable after portable backup schema upgrade', () async {
    final store = PlantStore();
    await store.load();
    await store.restoreBackup({
      'format': 'meu-jardim-ai-backup',
      'schemaVersion': 1,
      'plants': [makePlant('legacy-backup', 'Samambaia').toJson()],
      'deletedPlantIds': <String>[],
      'analysisHistory': <String, dynamic>{},
      'appPreferences': <String, dynamic>{},
    });
    expect(store.plants.single.id, 'legacy-backup');
  });

  test('corrupt embedded photo data is rejected before replacing current plants', () async {
    final store = PlantStore();
    await store.load();
    await store.add(makePlant('keep-current', 'Jiboia'));
    final before = store.plants.map((plant) => plant.id).toList();
    expect(
      store.restoreBackup({
        'format': 'meu-jardim-ai-backup',
        'schemaVersion': 2,
        'plants': [makePlant('replacement', 'Samambaia').toJson()],
        'deletedPlantIds': <String>[],
        'analysisHistory': <String, dynamic>{},
        'appPreferences': <String, dynamic>{},
        'photoAssets': {
          '/old/photo.jpg': {'extension': 'jpg', 'bytesBase64': 'not-base64!'},
        },
      }),
      throwsFormatException,
    );
    expect(store.plants.map((plant) => plant.id).toList(), before);
  });

}
