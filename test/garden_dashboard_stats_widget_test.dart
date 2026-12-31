import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_jardim_ai/features/dashboard/presentation/home_shell.dart';
import 'package:meu_jardim_ai/features/plants/domain/plant.dart';

Plant _plant({
  required String id,
  required String name,
  required int health,
  bool fruitBearing = false,
  List<PlantCareTask> careTasks = const [],
}) => Plant(
  id: id,
  name: name,
  scientificName: 'Species $name',
  health: health,
  location: 'Quintal',
  nextTask: 'Regar',
  overdueDays: 0,
  isFruitBearing: fruitBearing,
  careTasks: careTasks,
);

void main() {
  testWidgets('dashboard shows garden totals and average health', (tester) async {
    final plants = [
      _plant(id: '1', name: 'Mangueira', health: 80, fruitBearing: true),
      _plant(id: '2', name: 'Samambaia', health: 40),
    ];

    await tester.pumpWidget(MaterialApp(
      home: DashboardPage(plants: plants, loading: false),
    ));

    expect(find.text('Visão geral do jardim'), findsOneWidget);
    expect(find.text('2'), findsNWidgets(2));
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Saúde média'), findsOneWidget);
    expect(find.text('Frutíferas'), findsOneWidget);
  });

  testWidgets('dashboard shows overdue care count', (tester) async {
    final overdue = PlantCareTask(
      id: 'care-1',
      title: 'Regar',
      intervalDays: 7,
      nextDueAt: DateTime.now().subtract(const Duration(days: 2)),
    );

    await tester.pumpWidget(MaterialApp(
      home: DashboardPage(
        plants: [
          _plant(id: '1', name: 'Rosa', health: 85, careTasks: [overdue]),
        ],
        loading: false,
      ),
    ));

    expect(find.text('1 cuidado atrasado'), findsOneWidget);
    expect(find.text('Precisam de atenção'), findsOneWidget);
  });

  testWidgets('dashboard statistics are hidden while loading', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: DashboardPage(plants: [], loading: true),
    ));

    expect(find.text('Visão geral do jardim'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });
}
