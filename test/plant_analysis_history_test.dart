import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_jardim_ai/features/diagnosis/data/plant_analysis_history.dart';
import 'package:meu_jardim_ai/features/diagnosis/domain/plant_analysis.dart';
import 'package:shared_preferences/shared_preferences.dart';

PlantAnalysis analysis(int day, {int score = 80}) => PlantAnalysis(
  commonName: 'Jiboia',
  scientificName: 'Epipremnum aureum',
  identificationConfidence: 95,
  healthScore: score,
  observedSigns: const ['Folhas firmes'],
  possibleIssues: const [],
  careRecommendations: const ['Manter luz indireta'],
  uncertainty: 'Avaliação visual.',
  createdAt: DateTime(2026, 12, day),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('loads an empty history when stored JSON is corrupted', () async {
    SharedPreferences.setMockInitialValues({
      'plant_analysis_history.plant-1': '[json inválido',
    });

    final result = await PlantAnalysisHistory().load('plant-1');

    expect(result, isEmpty);
  });

  test('ignores invalid records and keeps valid analysis entries', () async {
    final valid = analysis(30).toJson();
    SharedPreferences.setMockInitialValues({
      'plant_analysis_history.plant-1': jsonEncode([
        valid,
        'registro inválido',
        {'commonName': 'Registro incompleto', 'createdAt': 42},
      ]),
    });

    final result = await PlantAnalysisHistory().load('plant-1');

    expect(result, hasLength(1));
    expect(result.single.commonName, 'Jiboia');
  });

  test('keeps the newest 30 analyses when saving', () async {
    final history = PlantAnalysisHistory();
    for (var day = 1; day <= 31; day++) {
      await history.save('plant-1', analysis(day, score: day));
    }

    final result = await history.load('plant-1');

    expect(result, hasLength(30));
    expect(result.first.healthScore, 31);
    expect(result.last.healthScore, 2);
  });

  test('saves a new analysis even when the previous JSON is corrupted', () async {
    SharedPreferences.setMockInitialValues({
      'plant_analysis_history.plant-1': '{broken',
    });

    final history = PlantAnalysisHistory();
    await history.save('plant-1', analysis(31));

    final result = await history.load('plant-1');

    expect(result, hasLength(1));
    expect(result.single.commonName, 'Jiboia');
  });
}
