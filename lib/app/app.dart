import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../features/dashboard/presentation/home_shell.dart';

class MeuJardimApp extends StatelessWidget {
  const MeuJardimApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Meu Jardim AI',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const HomeShell(),
      );
}
