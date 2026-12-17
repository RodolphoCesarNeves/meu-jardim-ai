import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
class RemindersPage extends StatelessWidget {
  const RemindersPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Lembretes')), body: ListView(padding: const EdgeInsets.all(18), children: const [
    Text('Hoje e próximos dias', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
    Card(child: ListTile(leading: Icon(Icons.circle, color: AppColors.danger), title: Text('Inspecionar Seriguela'), subtitle: Text('Atrasado • 71 dias'))),
    Card(child: ListTile(leading: Icon(Icons.circle, color: AppColors.amber), title: Text('Inspeção do Azulzinho'), subtitle: Text('Atrasado • 4 dias'))),
    Card(child: ListTile(leading: Icon(Icons.circle, color: AppColors.emerald), title: Text('Verificar umidade da Jiboia'), subtitle: Text('Rotina sugerida'))),
  ]));
}
