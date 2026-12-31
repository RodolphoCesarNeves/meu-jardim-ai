import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/plant_analysis.dart';

class PlantAnalysisHistory {
  static const _maxEntries = 30;

  static String _key(String plantId) => 'plant_analysis_history.$plantId';

  List<PlantAnalysis> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return <PlantAnalysis>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <PlantAnalysis>[];

      final entries = <PlantAnalysis>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        try {
          entries.add(
            PlantAnalysis.fromJson(Map<String, dynamic>.from(item)),
          );
        } on Object {
          // Ignore an invalid record without losing the remaining history.
        }
      }
      return entries.take(_maxEntries).toList();
    } on FormatException {
      return <PlantAnalysis>[];
    } on TypeError {
      return <PlantAnalysis>[];
    }
  }

  Future<void> save(String plantId, PlantAnalysis analysis) async {
    final prefs = await SharedPreferences.getInstance();
    final entries = _decode(prefs.getString(_key(plantId)));
    entries.insert(0, analysis);
    if (entries.length > _maxEntries) {
      entries.removeRange(_maxEntries, entries.length);
    }
    await prefs.setString(
      _key(plantId),
      jsonEncode(entries.map((entry) => entry.toJson()).toList()),
    );
  }

  Future<List<PlantAnalysis>> load(String plantId) async {
    final prefs = await SharedPreferences.getInstance();
    return _decode(prefs.getString(_key(plantId)));
  }
}
