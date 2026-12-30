import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:meu_jardim_ai/app/app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('renders dashboard and navigation', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MeuJardimApp()));
    await tester.pumpAndSettle();

    expect(find.text('MEU JARDIM'), findsOneWidget);
    expect(find.text('Seu espaço verde'), findsOneWidget);
    expect(find.text('Plantas'), findsOneWidget);
    expect(find.text('Lembretes'), findsOneWidget);
    expect(find.text('Config.'), findsOneWidget);

    await tester.tap(find.text('Lembretes'));
    await tester.pumpAndSettle();
    expect(find.text('Lembretes'), findsWidgets);
  });
}
