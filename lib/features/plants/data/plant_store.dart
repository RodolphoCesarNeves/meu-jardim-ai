import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/plant.dart';
import 'demo_plants.dart';

class PlantStore extends ChangeNotifier {
  PlantStore({SharedPreferences? preferences}) : _preferences = preferences;
  static const storageKey = 'meu_jardim_ai.plants.v1';
  static const deletedStorageKey = 'meu_jardim_ai.deleted_plants.v1';
  static const historyPrefix = 'plant_analysis_history.';
  SharedPreferences? _preferences;
  final List<Plant> _plants = [];
  final Set<String> _deletedPlantIds = {};
  bool _loading = true;
  String? _error;
  List<Plant> get plants => List.unmodifiable(_plants);
  bool get isLoading => _loading;
  String? get error => _error;
  Set<String> get deletedPlantIds => Set.unmodifiable(_deletedPlantIds);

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
    final baseName = original.name.replaceFirst(RegExp(r'\\s+2
    _plants.removeWhere((item) => item.id == id);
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
    return {
      'format': 'meu-jardim-ai-backup',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'plants': _plants.map((plant) => plant.toJson()).toList(),
      'deletedPlantIds': _deletedPlantIds.toList()..sort(),
      'analysisHistory': histories,
      'appPreferences': appPreferences,
    };
  }

  Future<void> restoreBackup(Map<String, dynamic> backup) async {
    if (backup['format'] != 'meu-jardim-ai-backup' || backup['schemaVersion'] != 1) {
      throw const FormatException('Arquivo de backup incompatível ou versão não suportada.');
    }
    final rawPlants = backup['plants'];
    final rawDeleted = backup['deletedPlantIds'];
    final rawHistory = backup['analysisHistory'];
    final rawAppPreferences = backup['appPreferences'] ?? <String, dynamic>{};
    if (rawPlants is! List || rawDeleted is! List || rawHistory is! Map || rawAppPreferences is! Map) {
      throw const FormatException('O backup está incompleto ou possui estrutura inválida.');
    }
    final restoredPlants = rawPlants.map((item) {
      if (item is! Map) throw const FormatException('Registro de planta inválido.');
      return Plant.fromJson(Map<String, dynamic>.from(item));
    }).toList();
    final ids = restoredPlants.map((plant) => plant.id).toSet();
    if (ids.length != restoredPlants.length) {
      throw const FormatException('O backup contém identificadores de plantas duplicados.');
    }
    final deleted = rawDeleted.map((id) => id.toString()).toSet();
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
    _plants..clear()..addAll(restoredPlants);
    _deletedPlantIds..clear()..addAll(deleted);
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    _preferences ??= await SharedPreferences.getInstance();
    await _preferences!.setString(
      storageKey,
      jsonEncode(_plants.map((plant) => plant.toJson()).toList()),
    );
    await _preferences!.setStringList(deletedStorageKey, _deletedPlantIds.toList()..sort());
  }
}
), '');
    final copy = original.copyWith(name: newName?.trim().isNotEmpty == true ? newName!.trim() : '$baseName 2');
    final duplicate = Plant(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: copy.name, scientificName: copy.scientificName, health: copy.health,
      location: copy.location, nextTask: copy.nextTask, overdueDays: copy.overdueDays,
      imagePath: copy.imagePath, photos: copy.photos,
      careTasks: copy.careTasks.map((task) => task.copyWith()).toList(),
      diaryEntries: copy.diaryEntries.map((entry) => PlantDiaryEntry(
        id: DateTime.now().microsecondsSinceEpoch.toString() + entry.id,
        title: entry.title, category: entry.category, occurredAt: entry.occurredAt, note: entry.note,
      )).toList(),
      environment: copy.environment, method: copy.method, potSize: copy.potSize,
      potType: copy.potType, substrates: copy.substrates, createdAt: DateTime.now(),
    );
    await add(duplicate);
    return duplicate;
  }

  Future<void> remove(String id) async {
    _plants.removeWhere((item) => item.id == id);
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
    return {
      'format': 'meu-jardim-ai-backup',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'plants': _plants.map((plant) => plant.toJson()).toList(),
      'deletedPlantIds': _deletedPlantIds.toList()..sort(),
      'analysisHistory': histories,
      'appPreferences': appPreferences,
    };
  }

  Future<void> restoreBackup(Map<String, dynamic> backup) async {
    if (backup['format'] != 'meu-jardim-ai-backup' || backup['schemaVersion'] != 1) {
      throw const FormatException('Arquivo de backup incompatível ou versão não suportada.');
    }
    final rawPlants = backup['plants'];
    final rawDeleted = backup['deletedPlantIds'];
    final rawHistory = backup['analysisHistory'];
    final rawAppPreferences = backup['appPreferences'] ?? <String, dynamic>{};
    if (rawPlants is! List || rawDeleted is! List || rawHistory is! Map || rawAppPreferences is! Map) {
      throw const FormatException('O backup está incompleto ou possui estrutura inválida.');
    }
    final restoredPlants = rawPlants.map((item) {
      if (item is! Map) throw const FormatException('Registro de planta inválido.');
      return Plant.fromJson(Map<String, dynamic>.from(item));
    }).toList();
    final ids = restoredPlants.map((plant) => plant.id).toSet();
    if (ids.length != restoredPlants.length) {
      throw const FormatException('O backup contém identificadores de plantas duplicados.');
    }
    final deleted = rawDeleted.map((id) => id.toString()).toSet();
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
    _plants..clear()..addAll(restoredPlants);
    _deletedPlantIds..clear()..addAll(deleted);
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    _preferences ??= await SharedPreferences.getInstance();
    await _preferences!.setString(
      storageKey,
      jsonEncode(_plants.map((plant) => plant.toJson()).toList()),
    );
    await _preferences!.setStringList(deletedStorageKey, _deletedPlantIds.toList()..sort());
  }
}
