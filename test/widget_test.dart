import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:meu_jardim_ai/app/app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('renders dashboard and navigation without placeholder sensors', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MeuJardimApp()));
    await tester.pumpAndSettle();

    expect(find.text('MEU JARDIM'), findsOneWidget);
    expect(find.text('Plantas'), findsWidgets);
    expect(find.textContaining('cuidados atrasados'), findsOneWidget);
    expect(find.text('Sensores de solo'), findsNothing);
    expect(find.text('Clima do Jardim'), findsNothing);

    await tester.tap(find.text('Config.'));
    await tester.pumpAndSettle();
    expect(find.text('Configurações'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
    expect(find.text('Notificações'), findsOneWidget);
    expect(find.text('Sobre'), findsOneWidget);

    await tester.tap(find.text('Backup e restauração'));
    await tester.pumpAndSettle();
    expect(find.text('Exportar e compartilhar backup'), findsOneWidget);
    expect(find.text('Importar / restaurar backup'), findsOneWidget);
  });
}
