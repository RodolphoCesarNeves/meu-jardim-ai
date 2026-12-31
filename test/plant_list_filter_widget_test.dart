import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_jardim_ai/features/dashboard/presentation/home_shell.dart';
import 'package:meu_jardim_ai/features/plants/domain/plant.dart';

Plant _plant({
  required String id,
  required String name,
  required String species,
  required String location,
  bool fruitBearing = false,
  int health = 90,
}) => Plant(
  id: id,
  name: name,
  scientificName: species,
  health: health,
  location: location,
  nextTask: 'Regar',
  overdueDays: 0,
  isFruitBearing: fruitBearing,
);

void main() {
  final plants = [
    _plant(
      id: '1',
      name: 'Mangueira',
      species: 'Mangifera indica',
      location: 'Quintal',
      fruitBearing: true,
    ),
    _plant(
      id: '2',
      name: 'Samambaia',
      species: 'Nephrolepis exaltata',
      location: 'Varanda',
      health: 45,
    ),
  ];

  testWidgets('plant list searches by common name, species and location',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: PlantsPage(plants: plants, loading: false),
    ));

    expect(find.text('Mangueira'), findsOneWidget);
    expect(find.text('Samambaia'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      'Nephrolepis',
    );
    await tester.pump();

    expect(find.text('Samambaia'), findsOneWidget);
    expect(find.text('Mangueira'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Quintal');
    await tester.pump();

    expect(find.text('Mangueira'), findsOneWidget);
    expect(find.text('Samambaia'), findsNothing);
  });

  testWidgets('fruit filter shows only fruit-bearing plants', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: PlantsPage(plants: plants, loading: false),
    ));

    await tester.tap(find.widgetWithText(ChoiceChip, 'Frutíferas'));
    await tester.pump();

    expect(find.text('Mangueira'), findsOneWidget);
    expect(find.text('Samambaia'), findsNothing);
  });

  testWidgets('attention filter shows plants with health below 70',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: PlantsPage(plants: plants, loading: false),
    ));

    await tester.tap(find.widgetWithText(ChoiceChip, 'Precisam de atenção'));
    await tester.pump();

    expect(find.text('Samambaia'), findsOneWidget);
    expect(find.text('Mangueira'), findsNothing);
  });
}
