import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/plant.dart';
import 'demo_plants.dart';
import 'plant_photo_storage.dart';

class PlantStore extends ChangeNotifier {
  PlantStore({SharedPreferences? preferences}) : _preferences = preferences;
  static const storageKey = 'meu_jardim_ai.plants.v1';
  static const deletedStorageKey = 'meu_jardim_ai.deleted_plants.v1';
  static const trashStorageKey = 'meu_jardim_ai.trash_plants.v1';
  static const historyPrefix = 'plant_analysis_history.';
  static const lastLocalMutationKey = 'meu_jardim_ai.backup.last_local_mutation.v1';
  SharedPreferences? _preferences;
  final List<Plant> _plants = [];
  final Set<String> _deletedPlantIds = {};
  final Map<String, Plant> _trash = {};
  bool _loading = true;
  String? _error;
  List<Plant> get plants => List.unmodifiable(_plants);
  bool get isLoading => _loading;
  String? get error => _error;
  Set<String> get deletedPlantIds => Set.unmodifiable(_deletedPlantIds);
  List<Plant> get trashedPlants => List.unmodifiable(_trash.values);

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    try {
      _preferences ??= await SharedPreferences.getInstance();
      final raw = _preferences!.getString(storageKey);
      _plants
        ..clear()
        ..addAll(raw == null
            ? demoPlants
            : (jsonDecode(raw) as List<dynamic>).map(
                (item) => Plant.fromJson(item as Map<String, dynamic>),
              ));
      _deletedPlantIds
        ..clear()
        ..addAll(_preferences!.getStringList(deletedStorageKey) ?? const []);
      final rawTrash = _preferences!.getString(trashStorageKey);
      _trash
        ..clear()
        ..addAll(rawTrash == null
            ? const <String, Plant>{}
            : (jsonDecode(rawTrash) as Map<String, dynamic>).map(
                (id, item) => MapEntry(id, Plant.fromJson(item as Map<String, dynamic>)),
              ));
      if (raw == null) await _persist();
      _error = null;
    } catch (_) {
      _plants..clear()..addAll(demoPlants);
      _error = 'Não foi possível ler os dados salvos. Exibindo dados iniciais.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> add(Plant plant) async {
    if (_plants.any((item) => item.id == plant.id)) {
      throw ArgumentError('Já existe uma planta com este identificador.');
    }
    _deletedPlantIds.remove(plant.id);
    _trash.remove(plant.id);
    _plants.insert(0, plant);
    await _persist();
    notifyListeners();
  }

  Future<void> update(Plant plant) async {
    final index = _plants.indexWhere((item) => item.id == plant.id);
    if (index < 0) throw StateError('Planta não encontrada.');
    _plants[index] = plant;
    await _persist();
    notifyListeners();
  }


  Future<void> archive(String id) async {
    final index = _plants.indexWhere((item) => item.id == id);
    if (index < 0) throw StateError('Planta não encontrada.');
    _plants[index] = _plants[index].copyWith(archivedAt: DateTime.now());
    await _persist();
    notifyListeners();
  }

  Future<void> restoreArchived(String id) async {
    final index = _plants.indexWhere((item) => item.id == id);
    if (index < 0) throw StateError('Planta arquivada não encontrada.');
    _plants[index] = _plants[index].copyWith(clearArchivedAt: true);
    await _persist();
    notifyListeners();
  }

  Future<Plant> splitPlant(String id, {String? newName}) async {
    final original = _plants.firstWhere((item) => item.id == id,
      orElse: () => throw StateError('Planta não encontrada.'));
    final baseName = original.name.endsWith(' 2')
        ? original.name.substring(0, original.name.length - 2)
        : original.name;
    final copyName = newName != null && newName.trim().isNotEmpty
        ? newName.trim()
        : '$baseName 2';
    final now = DateTime.now();
    final duplicate = Plant(
      id: now.microsecondsSinceEpoch.toString(),
      name: copyName,
      scientificName: original.scientificName,
      health: original.health,
      location: original.location,
      nextTask: original.nextTask,
      overdueDays: original.overdueDays,
      imagePath: original.imagePath,
      photos: original.photos,
      careTasks: original.careTasks.map((task) => task.copyWith()).toList(),
      diaryEntries: original.diaryEntries.map((entry) => PlantDiaryEntry(
        id: now.microsecondsSinceEpoch.toString() + '_' + entry.id,
        title: entry.title,
        category: entry.category,
        occurredAt: entry.occurredAt,
        note: entry.note,
      )).toList(),
      environment: original.environment,
      method: original.method,
      potSize: original.potSize,
      potType: original.potType,
      substrates: original.substrates,
      createdAt: now,
      isFruitBearing: original.isFruitBearing,
      fruitingMonths: original.fruitingMonths.toSet().toList()..sort(),
      harvestMonths: original.harvestMonths.toSet().toList()..sort(),
    );
    await add(duplicate);
    return duplicate;
  }

  Future<void> remove(String id) async {
    final index = _plants.indexWhere((item) => item.id == id);
    if (index < 0) throw StateError('Planta não encontrada.');
    final removed = _plants.removeAt(index);
    _trash[id] = removed;
    _deletedPlantIds.add(id);
    await _persist();
    notifyListeners();
  }

  Future<void> restoreDeleted(String id) async {
    final plant = _trash.remove(id);
    if (plant == null) throw StateError('Planta não encontrada na lixeira.');
    if (_plants.any((item) => item.id == id)) {
      _trash[id] = plant;
      throw StateError('Já existe uma planta ativa com este identificador.');
    }
    _deletedPlantIds.remove(id);
    _plants.insert(0, plant);
    await _persist();
    notifyListeners();
  }

  Future<void> permanentlyDelete(String id) async {
    if (!_trash.containsKey(id)) throw StateError('Planta não encontrada na lixeira.');
    _trash.remove(id);
    _deletedPlantIds.add(id);
    await _persist();
    notifyListeners();
  }

  Future<Map<String, Object?>> createBackup() async {
    _preferences ??= await SharedPreferences.getInstance();
    final histories = <String, Object?>{};
    final appPreferences = <String, Object?>{};
    for (final key in _preferences!.getKeys().where((key) => key.startsWith('meu_jardim_ai.profile.') || key.startsWith('meu_jardim_ai.notifications.'))) {
      appPreferences[key] = _preferences!.get(key);
    }
    for (final key in _preferences!.getKeys().where((key) => key.startsWith(historyPrefix))) {
      final raw = _preferences!.getString(key);
      if (raw != null) histories[key] = jsonDecode(raw);
    }
    const maxPhotoBytes = 8 * 1024 * 1024;
    const maxTotalPhotoBytes = 24 * 1024 * 1024;
    var totalPhotoBytes = 0;
    final photoAssets = <String, Object?>{};
    for (final plant in <Plant>[..._plants, ..._trash.values]) {
      for (final photoPath in plant.allPhotos) {
        if (photoAssets.containsKey(photoPath)) continue;
        final photoFile = File(photoPath);
        if (!await photoFile.exists()) continue;
        final length = await photoFile.length();
        if (length > maxPhotoBytes || totalPhotoBytes + length > maxTotalPhotoBytes) {
          throw StateError('O backup excede o limite de fotografias. Cada imagem deve ter até 8 MB e o total até 24 MB.');
        }
        final extension = photoPath.contains('.') ? photoPath.split('.').last.toLowerCase() : 'jpg';
        final bytes = await photoFile.readAsBytes();
        totalPhotoBytes += bytes.length;
        photoAssets[photoPath] = {
          'extension': extension,
          'bytesBase64': base64Encode(bytes),
        };
      }
    }
    return {
      'format': 'meu-jardim-ai-backup',
      'schemaVersion': 3,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'plants': _plants.map((plant) => plant.toJson()).toList(),
      'deletedPlants': _trash.values.map((plant) => plant.toJson()).toList(),
      'deletedPlantIds': _deletedPlantIds.toList()..sort(),
      'analysisHistory': histories,
      'appPreferences': appPreferences,
      'photoAssets': photoAssets,
    };
  }

  Future<Map<String, Object?>> createDataOnlyBackup() async {
    _preferences ??= await SharedPreferences.getInstance();
    final histories = <String, Object?>{};
    final appPreferences = <String, Object?>{};
    for (final key in _preferences!.getKeys().where((key) =>
        key.startsWith('meu_jardim_ai.profile.') ||
        key.startsWith('meu_jardim_ai.notifications.'))) {
      appPreferences[key] = _preferences!.get(key);
    }
    for (final key in _preferences!.getKeys().where((key) => key.startsWith(historyPrefix))) {
      final raw = _preferences!.getString(key);
      if (raw != null) histories[key] = jsonDecode(raw);
    }

    Map<String, Object?> withoutPhotos(Plant plant) {
      final data = Map<String, Object?>.from(plant.toJson());
      data['imagePath'] = null;
      data['photos'] = <String>[];
      return data;
    }

    return {
      'format': 'meu-jardim-ai-backup',
      'schemaVersion': 3,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'syncMode': 'data-only',
      'plants': _plants.map(withoutPhotos).toList(),
      'deletedPlants': _trash.values.map(withoutPhotos).toList(),
      'deletedPlantIds': _deletedPlantIds.toList()..sort(),
      'analysisHistory': histories,
      'appPreferences': appPreferences,
      'photoAssets': <String, Object?>{},
    };
  }

  Future<void> restoreBackup(Map<String, dynamic> backup, {bool preserveLocalPhotos = false}) async {
    final schemaVersion = backup['schemaVersion'];
    if (backup['format'] != 'meu-jardim-ai-backup' || (schemaVersion != 1 && schemaVersion != 2 && schemaVersion != 3)) {
      throw const FormatException('Arquivo de backup incompatível ou versão não suportada.');
    }
    final rawPlants = backup['plants'];
    final rawDeletedPlants = backup['deletedPlants'] ?? <dynamic>[];
    final rawDeleted = backup['deletedPlantIds'];
    final rawHistory = backup['analysisHistory'];
    final rawAppPreferences = backup['appPreferences'] ?? <String, dynamic>{};
    final rawPhotoAssets = backup['photoAssets'] ?? <String, dynamic>{};
    if (rawPlants is! List || rawDeleted is! List || rawDeletedPlants is! List || rawHistory is! Map || rawAppPreferences is! Map || rawPhotoAssets is! Map) {
      throw const FormatException('O backup está incompleto ou possui estrutura inválida.');
    }
    final restoredPlants = rawPlants.map((item) {
      if (item is! Map) throw const FormatException('Registro de planta inválido.');
      return Plant.fromJson(Map<String, dynamic>.from(item));
    }).toList();
    final restoredTrash = rawDeletedPlants.map((item) {
      if (item is! Map) throw const FormatException('Registro da lixeira inválido.');
      return Plant.fromJson(Map<String, dynamic>.from(item));
    }).toList();
    final allRestoredIds = [...restoredPlants, ...restoredTrash].map((plant) => plant.id).toList();
    final ids = allRestoredIds.toSet();
    if (ids.length != allRestoredIds.length) {
      throw const FormatException('O backup contém identificadores de plantas duplicados.');
    }
    final deleted = rawDeleted.map((id) => id.toString()).toSet();
    final photoAssets = <String, ({List<int> bytes, String extension})>{};
    for (final entry in rawPhotoAssets.entries) {
      if (entry.value is! Map) {
        throw const FormatException('Metadados de fotografia inválidos no backup.');
      }
      final asset = Map<String, dynamic>.from(entry.value as Map);
      final encoded = asset['bytesBase64'];
      if (encoded is! String || encoded.isEmpty) {
        throw const FormatException('Arquivo de fotografia inválido no backup.');
      }
      try {
        photoAssets[entry.key.toString()] = (
          bytes: base64Decode(encoded),
          extension: asset['extension'] as String? ?? 'jpg',
        );
      } on FormatException {
        throw const FormatException('Uma fotografia do backup está corrompida.');
      }
    }
    final restoredWithPhotos = <Plant>[];
    final restoredTrashWithPhotos = <Plant>[];
    final localById = <String, Plant>{
      for (final plant in [..._plants, ..._trash.values]) plant.id: plant,
    };
    final isDataOnly = backup['syncMode'] == 'data-only';
    final trashIds = restoredTrash.map((plant) => plant.id).toSet();
    final restoredPhotoPaths = <String, String>{};
    final photoStorage = PlantPhotoStorage();
    for (final plant in [...restoredPlants, ...restoredTrash]) {
      Future<String?> restorePhoto(String? path) async {
        if (path == null || path.isEmpty) return path;
        final existing = restoredPhotoPaths[path];
        if (existing != null) return existing;
        final asset = photoAssets[path];
        if (asset == null) return path;
        final restoredPath = await photoStorage.persistBytes(asset.bytes, plant.id, extension: asset.extension);
        restoredPhotoPaths[path] = restoredPath;
        return restoredPath;
      }
      final local = localById[plant.id];
      final newCover = preserveLocalPhotos && isDataOnly && local != null
          ? local.imagePath
          : await restorePhoto(plant.imagePath);
      final newPhotos = <String>[];
      if (preserveLocalPhotos && isDataOnly && local != null) {
        newPhotos.addAll(local.photos);
      } else {
        for (final path in plant.photos) {
          newPhotos.add(await restorePhoto(path) ?? path);
        }
      }
      final restoredPlant = plant.copyWith(imagePath: newCover, photos: newPhotos);
      if (trashIds.contains(plant.id)) {
        restoredTrashWithPhotos.add(restoredPlant);
      } else {
        restoredWithPhotos.add(restoredPlant);
      }
    }
    final history = <String, String>{};
    for (final entry in rawHistory.entries) {
      final key = entry.key.toString();
      if (!key.startsWith(historyPrefix)) {
        throw const FormatException('O backup contém uma chave de histórico inválida.');
      }
      history[key] = jsonEncode(entry.value);
    }

    _preferences ??= await SharedPreferences.getInstance();
    for (final key in _preferences!.getKeys().where((key) => key.startsWith(historyPrefix)).toList()) {
      await _preferences!.remove(key);
    }
    for (final entry in history.entries) {
      await _preferences!.setString(entry.key, entry.value);
    }
    for (final key in _preferences!.getKeys().where((key) => key.startsWith('meu_jardim_ai.profile.') || key.startsWith('meu_jardim_ai.notifications.')).toList()) {
      await _preferences!.remove(key);
    }
    for (final entry in rawAppPreferences.entries) {
      final key = entry.key.toString();
      if (key.startsWith('meu_jardim_ai.profile.') || key.startsWith('meu_jardim_ai.notifications.')) {
        final value = entry.value;
        if (value is String) await _preferences!.setString(key, value);
        if (value is bool) await _preferences!.setBool(key, value);
      }
    }
    _plants..clear()..addAll(restoredWithPhotos);
    _trash..clear()..addEntries(restoredTrashWithPhotos.map((plant) => MapEntry(plant.id, plant)));
    _deletedPlantIds..clear()..addAll(deleted);
    await _persist(recordLocalMutation: false);
    final exportedAt = DateTime.tryParse(backup['exportedAt']?.toString() ?? '') ?? DateTime.now();
    await _preferences!.setInt(lastLocalMutationKey, exportedAt.millisecondsSinceEpoch);
    notifyListeners();
  }

  Future<void> _persist({bool recordLocalMutation = true}) async {
    _preferences ??= await SharedPreferences.getInstance();
    await _preferences!.setString(
      storageKey,
      jsonEncode(_plants.map((plant) => plant.toJson()).toList()),
    );
    await _preferences!.setStringList(deletedStorageKey, _deletedPlantIds.toList()..sort());
    await _preferences!.setString(trashStorageKey, jsonEncode(
      _trash.map((id, plant) => MapEntry(id, plant.toJson())),
    ));
    if (recordLocalMutation) {
      await _preferences!.setInt(lastLocalMutationKey, DateTime.now().millisecondsSinceEpoch);
    }
  }

  Future<String> mergeBackup(Map<String, dynamic> remoteBackup) async {
    if (remoteBackup['format'] != 'meu-jardim-ai-backup') {
      throw const FormatException('Arquivo de backup incompatível.');
    }
    final remoteExportedAt = DateTime.tryParse(remoteBackup['exportedAt']?.toString() ?? '');
    if (remoteExportedAt == null) {
      throw const FormatException('O arquivo não possui uma data de sincronização válida.');
    }
    _preferences ??= await SharedPreferences.getInstance();
    final localMillis = _preferences!.getInt(lastLocalMutationKey) ?? 0;
    if (remoteExportedAt.millisecondsSinceEpoch > localMillis) {
      await restoreBackup(remoteBackup, preserveLocalPhotos: true);
      return 'remote';
    }
    if (remoteExportedAt.millisecondsSinceEpoch < localMillis) {
      return 'local';
    }
    return 'equal';
  }

  Future<void> markBackupSynchronized(DateTime timestamp) async {
    _preferences ??= await SharedPreferences.getInstance();
    await _preferences!.setInt(lastLocalMutationKey, timestamp.millisecondsSinceEpoch);
  }
}
