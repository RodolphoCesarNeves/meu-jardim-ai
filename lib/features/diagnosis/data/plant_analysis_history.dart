import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/plant_analysis.dart';

class PlantAnalysisHistory {
  static String _key(String plantId) => 'plant_analysis_history.$plantId';

  Future<void> save(String plantId, PlantAnalysis analysis) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_key(plantId));
    final entries = existing == null ? <dynamic>[] : jsonDecode(existing) as List<dynamic>;
    entries.insert(0, analysis.toJson());
    if (entries.length > 30) entries.removeRange(30, entries.length);
    await prefs.setString(_key(plantId), jsonEncode(entries));
  }

  Future<List<PlantAnalysis>> load(String plantId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(plantId));
    if (raw == null) return const [];
    return (jsonDecode(raw) as List<dynamic>)
        .map((item) => PlantAnalysis.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
