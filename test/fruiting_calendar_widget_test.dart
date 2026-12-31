import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_jardim_ai/features/dashboard/presentation/home_shell.dart';
import 'package:meu_jardim_ai/features/plants/domain/plant.dart';

Plant _plant({
  required bool fruitBearing,
  List<int> fruitingMonths = const [],
  List<int> harvestMonths = const [],
}) => Plant(
  id: 'mango-1',
  name: 'Mangueira do quintal',
  scientificName: 'Mangifera indica',
  health: 92,
  location: 'Quintal',
  nextTask: 'Regar',
  overdueDays: 0,
  isFruitBearing: fruitBearing,
  fruitingMonths: fruitingMonths,
  harvestMonths: harvestMonths,
);

void main() {
  testWidgets('dashboard calendar filters fruiting and harvest by selected month',
      (tester) async {
    final currentMonth = DateTime.now().month;
    final nextMonth = currentMonth == 12 ? 1 : currentMonth + 1;
    const monthNames = [
      'Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun',
      'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez',
    ];

    await tester.pumpWidget(MaterialApp(
      home: DashboardPage(
        plants: [
          _plant(
            fruitBearing: true,
            fruitingMonths: [currentMonth],
            harvestMonths: [nextMonth],
          ),
        ],
        loading: false,
      ),
    ));

    expect(find.text('Calendário de frutificação e colheita'), findsOneWidget);
    expect(find.text('Início da frutificação'), findsOneWidget);
    expect(find.text('Colheita'), findsOneWidget);
    expect(find.text('Mangueira do quintal'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, monthNames[nextMonth - 1]));
    await tester.pumpAndSettle();

    expect(find.text('Mangueira do quintal'), findsOneWidget);
    expect(find.text('Nenhuma planta cadastrada para este período.'),
        findsOneWidget);
  });

  testWidgets('dashboard hides fruiting calendar when there are no fruit plants',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: DashboardPage(
        plants: [_plant(fruitBearing: false)],
        loading: false,
      ),
    ));

    expect(find.text('Calendário de frutificação e colheita'), findsNothing);
  });
  testWidgets('plant listed in dashboard calendar has an action to open details',
      (tester) async {
    final currentMonth = DateTime.now().month;
    await tester.pumpWidget(MaterialApp(
      home: DashboardPage(
        plants: [
          _plant(
            fruitBearing: true,
            fruitingMonths: [currentMonth],
          ),
        ],
        loading: false,
      ),
    ));

    final plantTile = tester.widget<ListTile>(
      find.ancestor(
        of: find.text('Mangueira do quintal'),
        matching: find.byType(ListTile),
      ),
    );
    expect(plantTile.onTap, isNotNull);
  });

}
