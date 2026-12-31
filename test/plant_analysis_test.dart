import 'package:flutter_test/flutter_test.dart';
import 'package:meu_jardim_ai/features/diagnosis/domain/plant_analysis.dart';

void main() {
  test('analysis JSON preserves fruiting and harvest months', () {
    final analysis = PlantAnalysis.fromJson({
      'commonName': 'Mangueira',
      'scientificName': 'Mangifera indica',
      'identificationConfidence': 95,
      'healthScore': 90,
      'observedSigns': <String>[],
      'possibleIssues': <String>[],
      'careRecommendations': <String>[],
      'uncertainty': 'Estimativa sazonal.',
      'createdAt': '2026-12-30T12:00:00.000',
      'isFruitBearing': true,
      'fruitingMonths': [9, 8, 9, 13, 0],
      'harvestMonths': [12, 1, 12],
    });

    expect(analysis.isFruitBearing, isTrue);
    expect(analysis.fruitingMonths, [8, 9]);
    expect(analysis.harvestMonths, [1, 12]);
    expect(PlantAnalysis.fromJson(analysis.toJson()).harvestMonths, [1, 12]);
  });

  test('legacy analysis without fruiting fields remains compatible', () {
    final analysis = PlantAnalysis.fromJson({
      'commonName': 'Jiboia',
      'scientificName': 'Epipremnum aureum',
      'identificationConfidence': 90,
      'healthScore': 85,
      'observedSigns': <String>[],
      'possibleIssues': <String>[],
      'careRecommendations': <String>[],
      'uncertainty': 'Análise visual.',
      'createdAt': '2026-12-30T12:00:00.000',
    });

    expect(analysis.isFruitBearing, isFalse);
    expect(analysis.fruitingMonths, isEmpty);
    expect(analysis.harvestMonths, isEmpty);
  });
}
