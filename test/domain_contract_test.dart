import 'package:flutter_test/flutter_test.dart';
import 'package:meu_jardim_ai/features/plants/domain/plant.dart';
import 'package:meu_jardim_ai/features/diagnosis/domain/diagnosis_result.dart';

void main() {
  group('Plant domain entity', () {
    test('health percentage and overdue days have valid bounds', () {
      const plant = Plant(
        id: 'plant-1',
        name: 'Seriguela',
        scientificName: 'Spondias purpurea',
        health: 15,
        location: 'Quintal',
        nextTask: 'Inspecionar',
        overdueDays: 71,
      );
      expect(plant.health, inInclusiveRange(0, 100));
      expect(plant.overdueDays, greaterThanOrEqualTo(0));
      expect(plant.name, isNotEmpty);
    });

    test('default cultivation settings are outdoor soil', () {
      const plant = Plant(
        id: 'plant-2',
        name: 'Jiboia',
        scientificName: 'Epipremnum aureum',
        health: 90,
        location: 'Sala',
        nextTask: 'Avaliar umidade',
        overdueDays: 0,
      );
      expect(plant.environment, PlantEnvironment.outdoor);
      expect(plant.method, GrowingMethod.soil);
    });
  });

  group('Diagnosis result contract', () {
    test('finding coordinates are normalized', () {
      const finding = PlantFinding(
        title: 'Área alterada',
        description: 'Achado ilustrativo',
        severity: FindingSeverity.warning,
        x: .5,
        y: .25,
        radius: .1,
      );
      expect(finding.x, inInclusiveRange(0, 1));
      expect(finding.y, inInclusiveRange(0, 1));
      expect(finding.radius, inInclusiveRange(0, 1));
    });

    test('demonstration must be marked as illustrative', () {
      const result = DiagnosisResult(
        species: 'Não identificada',
        confidence: 0,
        summary: 'Demonstração',
        findings: [],
        nextSteps: [],
        isIllustrative: true,
      );
      expect(result.isIllustrative, isTrue);
      expect(result.confidence, 0);
    });
  });
}
