import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:meu_jardim_ai/features/plants/data/plant_providers.dart';
import 'package:meu_jardim_ai/features/plants/data/plant_store.dart';
import 'package:meu_jardim_ai/features/plants/domain/plant.dart';
import 'package:meu_jardim_ai/features/reminders/presentation/reminders_page.dart';

Plant _plant(String id, String name, DateTime due) => Plant(
  id: id,
  name: name,
  scientificName: '',
  health: 90,
  location: 'Quintal',
  nextTask: 'Cuidar',
  overdueDays: 0,
  careTasks: [
    PlantCareTask(
      id: 'task-$id',
      title: 'Regar $name',
      intervalDays: 7,
      nextDueAt: due,
      category: 'Rega',
    ),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('reminders filter overdue and today tasks', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = PlantStore();
    final now = DateTime.now();
    await store.add(_plant('late', 'Rosa', now.subtract(const Duration(days: 2))));
    await store.add(_plant('today', 'Jasmim', now));

    await tester.pumpWidget(ProviderScope(
      overrides: [plantStoreProvider.overrideWith((ref) => store)],
      child: const MaterialApp(home: RemindersPage()),
    ));

    expect(find.text('Regar Rosa'), findsOneWidget);
    expect(find.text('Regar Jasmim'), findsOneWidget);

    await tester.tap(find.text('Atrasados').last);
    await tester.pumpAndSettle();
    expect(find.text('Regar Rosa'), findsOneWidget);
    expect(find.text('Regar Jasmim'), findsNothing);

    await tester.tap(find.text('Hoje').last);
    await tester.pumpAndSettle();
    expect(find.text('Regar Rosa'), findsNothing);
    expect(find.text('Regar Jasmim'), findsOneWidget);
  });

  testWidgets('reminders search matches plant and care names', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = PlantStore();
    final now = DateTime.now();
    await store.add(_plant('a', 'Hortelã', now));
    await store.add(_plant('b', 'Alecrim', now));

    await tester.pumpWidget(ProviderScope(
      overrides: [plantStoreProvider.overrideWith((ref) => store)],
      child: const MaterialApp(home: RemindersPage()),
    ));

    await tester.enterText(find.byKey(const Key('reminders_search')), 'Alecrim');
    await tester.pumpAndSettle();
    expect(find.text('Regar Alecrim'), findsOneWidget);
    expect(find.text('Regar Hortelã'), findsNothing);
  });
}
