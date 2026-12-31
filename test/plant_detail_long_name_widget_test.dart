import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:meu_jardim_ai/features/dashboard/presentation/plant_detail_page.dart';
import 'package:meu_jardim_ai/features/plants/data/plant_providers.dart';
import 'package:meu_jardim_ai/features/plants/data/plant_store.dart';
import 'package:meu_jardim_ai/features/plants/domain/plant.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const longName =
      'Laranjeira-pera enxertada de produção tardia do pomar residencial';

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('plant detail displays the complete long common name',
      (tester) async {
    final store = PlantStore();
    await store.load();
    await store.add(const Plant(
      id: 'long-name-plant',
      name: longName,
      scientificName: 'Citrus × sinensis',
      health: 88,
      location: 'Quintal',
      nextTask: 'Regar',
      overdueDays: 0,
    ));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          plantStoreProvider.overrideWith((ref) => store),
        ],
        child: const MaterialApp(
          home: PlantDetailPage(
            plant: Plant(
              id: 'long-name-plant',
              name: longName,
              scientificName: 'Citrus × sinensis',
              health: 88,
              location: 'Quintal',
              nextTask: 'Regar',
              overdueDays: 0,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Detalhes da planta'), findsOneWidget);
    expect(find.text(longName), findsOneWidget);
    expect(find.text('Laranjeira ...'), findsNothing);
    expect(find.text('Citrus × sinensis'), findsOneWidget);

    final nameText = tester.widget<Text>(find.text(longName));
    expect(nameText.softWrap, isTrue);
    expect(nameText.maxLines, isNull);
    expect(nameText.overflow, isNull);
  });
}
