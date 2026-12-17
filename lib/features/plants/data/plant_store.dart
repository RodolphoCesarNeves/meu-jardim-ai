import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/plant.dart';
import 'demo_plants.dart';

class PlantStore extends ChangeNotifier {
  PlantStore({SharedPreferences? preferences}) : _preferences = preferences;
  static const _storageKey = 'meu_jardim_ai.plants.v1';
  SharedPreferences? _preferences;
  final List<Plant> _plants = [];
  bool _loading = true;
  String? _error;
  List<Plant> get plants => List.unmodifiable(_plants);
  bool get isLoading => _loading;
  String? get error => _error;

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    try {
      _preferences ??= await SharedPreferences.getInstance();
      final raw = _preferences!.getString(_storageKey);
      _plants
        ..clear()
        ..addAll(raw == null
            ? demoPlants
            : (jsonDecode(raw) as List<dynamic>).map(
                (item) => Plant.fromJson(item as Map<String, dynamic>),
              ));
      if (raw == null) await _persist();
      _error = null;
    } catch (_) {
      _plants
        ..clear()
        ..addAll(demoPlants);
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

  Future<void> remove(String id) async {
    _plants.removeWhere((item) => item.id == id);
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    _preferences ??= await SharedPreferences.getInstance();
    await _preferences!.setString(
      _storageKey,
      jsonEncode(_plants.map((plant) => plant.toJson()).toList()),
    );
  }
}
