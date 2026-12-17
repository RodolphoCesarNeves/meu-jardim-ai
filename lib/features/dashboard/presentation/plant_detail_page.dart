import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../plants/domain/plant.dart';
import 'edit_plant_page.dart';
class PlantDetailPage extends StatelessWidget {
  const PlantDetailPage({super.key, required this.plant});
  final Plant plant;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(plant.name), actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.share)), IconButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditPlantPage(plant: plant))), icon: const Icon(Icons.edit))]),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      Container(height: 180, decoration: BoxDecoration(color: AppColors.moss, borderRadius: BorderRadius.circular(18)), child: const Icon(Icons.local_florist, color: AppColors.emerald, size: 80)),
      Text(plant.scientificName, style: const TextStyle(color: AppColors.muted, fontStyle: FontStyle.italic)),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Perspectiva de recuperação', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const Text('Estimativa demonstrativa: 6–16 semanas'),
        const SizedBox(height: 12), const LinearProgressIndicator(value: .25),
        const Text('Início                         6 sem.                         16 sem.'),
      ]))),
      Card(child: Column(children: [
        const ListTile(title: Text('Plano de tratamento ativo'), subtitle: Text('Etapas demonstrativas')),
        CheckboxListTile(value: false, onChanged: (_) {}, title: const Text('Inspecionar caule')),
        CheckboxListTile(value: false, onChanged: (_) {}, title: const Text('Reavaliar substrato')),
      ])),
      const Card(child: ListTile(title: Text('Linha do tempo'), subtitle: Text('Histórico será persistido após integração do banco local.'))),
    ]),
  );
}
