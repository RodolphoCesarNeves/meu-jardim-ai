import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../plants/domain/plant.dart';
import '../../plants/data/plant_providers.dart';
import 'edit_plant_page.dart';
import '../../diagnosis/presentation/diagnosis_page.dart';

class PlantDetailPage extends ConsumerWidget {
  const PlantDetailPage({super.key, required this.plant});
  final Plant plant;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(
      title: Text(plant.name),
      actions: [
        IconButton(
          tooltip: 'Excluir planta',
          onPressed: () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Excluir planta?'),
                content: Text('Deseja remover "${plant.name}" deste dispositivo?'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                  FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir')),
                ],
              ),
            );
            if (confirmed == true) {
              await ref.read(plantStoreProvider).remove(plant.id);
              if (context.mounted) Navigator.pop(context);
            }
          },
          icon: const Icon(Icons.delete_outline),
        ),
        IconButton(
          tooltip: 'Editar planta',
          onPressed: () async {
            final updated = await Navigator.push<Plant>(
              context,
              MaterialPageRoute(builder: (_) => EditPlantPage(plant: plant)),
            );
            if (updated != null) {
              await ref.read(plantStoreProvider).update(updated);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Alterações salvas.')));
              }
            }
          },
          icon: const Icon(Icons.edit),
        ),
      ],
    ),
    body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 32), children: [
      ClipRRect(borderRadius: BorderRadius.circular(18), child: SizedBox(height: 190, child: plant.imagePath != null && File(plant.imagePath!).existsSync()
        ? Image.file(File(plant.imagePath!), fit: BoxFit.cover, width: double.infinity)
        : const ColoredBox(color: AppColors.moss, child: Center(child: Icon(Icons.local_florist, color: AppColors.emerald, size: 80))))),
      Text(plant.scientificName, style: const TextStyle(color: AppColors.muted, fontStyle: FontStyle.italic)),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Saúde registrada', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('${plant.health}% — informação inicial/editável na próxima evolução'),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: plant.health / 100),
            const SizedBox(height: 8),
            Text('Local: ${plant.location}'),
            Text('Ambiente: ${plant.environment == PlantEnvironment.indoor ? 'Interno' : 'Externo'}'),
            Text('Cultivo: ${switch (plant.method) { GrowingMethod.soil => 'Solo', GrowingMethod.hydroponic => 'Hidroponia', GrowingMethod.semiHydroponic => 'Semi-hidroponia' }}'),
            if (plant.potSize.isNotEmpty) Text('Vaso: ${plant.potType} • ${plant.potSize}'),
            if (plant.substrates.isNotEmpty) Text('Substratos: ${plant.substrates.join(', ')}'),
          ]),
        ),
      ),
      Card(
        child: Column(children: [
          const ListTile(title: Text('Próxima tarefa'), subtitle: Text('Lembrete cadastrado para acompanhamento')),
          ListTile(leading: const Icon(Icons.task_alt, color: AppColors.emerald), title: Text(plant.nextTask)),
          ListTile(leading: const Icon(Icons.history, color: AppColors.muted), title: Text(plant.overdueDays > 0 ? 'Atraso informado: ${plant.overdueDays} dias' : 'Sem atraso registrado')),
        ]),
      ),
      FilledButton.icon(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DiagnosisPage(plant: plant))),
        icon: const Icon(Icons.auto_awesome),
        label: const Text('Analisar planta com Gemini'),
      ),
    ])), 
  );
}
