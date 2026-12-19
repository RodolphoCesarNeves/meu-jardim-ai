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

  group('Plant care task schedule', () {
    test('recurring completion records application and advances from that date', () {
      final completedAt = DateTime.now();
      final task = PlantCareTask(
        id: 'care-1',
        title: 'Regar',
        intervalDays: 7,
        nextDueAt: completedAt.subtract(const Duration(days: 1)),
      );

      final completed = task.complete(completedAt);

      expect(completed.lastCompletedAt, completedAt);
      expect(completed.nextDueAt,
          DateTime(completedAt.year, completedAt.month, completedAt.day + 7));
      expect(completed.isCompleted, isTrue);
      expect(completed.isOverdue, isFalse);
    });

    test('a recurring completion becomes pending again on the next calendar day', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final completed = PlantCareTask(
        id: 'care-2',
        title: 'Adubar',
        intervalDays: 10,
        nextDueAt: yesterday,
      ).complete(yesterday);

      expect(completed.isCompleted, isFalse);
      expect(completed.nextDueAt,
          DateTime(yesterday.year, yesterday.month, yesterday.day + 10));
    });

    test('overdue days use calendar dates rather than elapsed 24-hour periods', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final task = PlantCareTask(
        id: 'care-3',
        title: 'Podar',
        intervalDays: 7,
        nextDueAt: DateTime(yesterday.year, yesterday.month, yesterday.day),
      );

      expect(task.isOverdue, isTrue);
      expect(task.overdueDays, 1);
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
