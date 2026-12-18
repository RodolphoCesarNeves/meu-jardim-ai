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

  Color _healthColor(int value) => value < 35 ? AppColors.danger : value < 70 ? AppColors.amber : AppColors.emerald;
  String _date(DateTime value) => '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  Future<void> _addCare(BuildContext context, WidgetRef ref, Plant current) async {
    final title = TextEditingController();
    final interval = TextEditingController(text: '7');
    final notes = TextEditingController();
    final accepted = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Adicionar cuidado recorrente'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: title, decoration: const InputDecoration(labelText: 'Cuidado (ex.: regar, inspecionar)')),
        TextField(controller: interval, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Repetir a cada quantos dias?')),
        TextField(controller: notes, decoration: const InputDecoration(labelText: 'Observações (opcional)')),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Adicionar')),
      ],
    ));
    if (accepted == true) {
      final days = int.tryParse(interval.text.trim());
      if (title.text.trim().isEmpty || days == null || days < 1 || days > 3650) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Informe um cuidado e uma frequência entre 1 e 3650 dias.')));
      } else {
        final task = PlantCareTask(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: title.text.trim(), intervalDays: days,
          nextDueAt: DateTime.now().add(Duration(days: days)), notes: notes.text.trim(),
        );
        await ref.read(plantStoreProvider).update(current.copyWith(careTasks: [...current.careTasks, task]));
      }
    }
    title.dispose(); interval.dispose(); notes.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plants = ref.watch(plantStoreProvider).plants;
    final current = plants.firstWhere((item) => item.id == plant.id, orElse: () => plant);
    final healthColor = _healthColor(current.health);
    final photos = current.allPhotos;
    final tasks = [...current.careTasks]..sort((a,b) => a.nextDueAt.compareTo(b.nextDueAt));
    return Scaffold(
      appBar: AppBar(
        title: Text(current.name),
        actions: [
          IconButton(tooltip: 'Excluir planta', onPressed: () async {
            final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
              title: const Text('Excluir planta?'), content: Text('Deseja remover "${current.name}" deste dispositivo?'),
              actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir'))],
            ));
            if (confirmed == true) { await ref.read(plantStoreProvider).remove(current.id); if (context.mounted) Navigator.pop(context); }
          }, icon: const Icon(Icons.delete_outline)),
          IconButton(tooltip: 'Editar planta', onPressed: () async {
            final updated = await Navigator.push<Plant>(context, MaterialPageRoute(builder: (_) => EditPlantPage(plant: current)));
            if (updated != null) await ref.read(plantStoreProvider).update(updated);
          }, icon: const Icon(Icons.edit)),
        ],
      ),
      body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(18,18,18,32), children: [
        ClipRRect(borderRadius: BorderRadius.circular(18), child: SizedBox(height: 210, child: current.imagePath != null && File(current.imagePath!).existsSync()
          ? Image.file(File(current.imagePath!), fit: BoxFit.cover, width: double.infinity)
          : const ColoredBox(color: AppColors.moss, child: Center(child: Icon(Icons.local_florist, color: AppColors.emerald, size: 80))))),
        Text(current.scientificName, style: const TextStyle(color: AppColors.muted, fontStyle: FontStyle.italic)),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            SizedBox(width: 92, height: 92, child: Stack(alignment: Alignment.center, children: [
              SizedBox.expand(child: CircularProgressIndicator(value: current.health / 100, strokeWidth: 9, color: healthColor, backgroundColor: healthColor.withValues(alpha: .16))),
              Text('${current.health}%', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: healthColor)),
            ])),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Saúde da planta', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text(current.health < 35 ? 'Crítica • precisa de cuidados' : current.health < 70 ? 'Atenção • saúde razoável' : 'Saudável', style: TextStyle(color: healthColor)),
              const SizedBox(height: 6),
              Text('Atualize com novos diagnósticos para acompanhar a evolução.', style: Theme.of(context).textTheme.bodySmall),
            ])),
          ]),
          const Divider(height: 24),
          Text('Local: ${current.location}'),
          Text('Ambiente: ${current.environment == PlantEnvironment.indoor ? 'Interno' : 'Externo'}'),
          Text('Cultivo: ${switch (current.method) { GrowingMethod.soil => 'Solo', GrowingMethod.hydroponic => 'Hidroponia', GrowingMethod.semiHydroponic => 'Semi-hidroponia' }}'),
          if (current.potSize.isNotEmpty) Text('Vaso: ${current.potType} • ${current.potSize}'),
          if (current.substrates.isNotEmpty) Text('Substratos: ${current.substrates.join(', ')}'),
        ]))),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(child: Text('Fotos e evolução', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            TextButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DiagnosisPage(plant: current))), icon: const Icon(Icons.add_a_photo), label: const Text('Nova foto / análise')),
          ]),
          if (photos.isEmpty) const Text('Nenhuma foto cadastrada.')
          else SizedBox(height: 90, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: photos.length, separatorBuilder: (_, __) => const SizedBox(width: 8), itemBuilder: (_, i) {
            final path = photos[i];
            return ClipRRect(borderRadius: BorderRadius.circular(10), child: path.isNotEmpty && File(path).existsSync() ? Image.file(File(path), width: 100, height: 90, fit: BoxFit.cover) : const SizedBox(width: 100, child: Icon(Icons.broken_image)));
          })),
        ]))),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(child: Text('Cronograma de cuidados', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            IconButton(onPressed: () => _addCare(context, ref, current), icon: const Icon(Icons.add_circle, color: AppColors.emerald), tooltip: 'Adicionar cuidado'),
          ]),
          if (tasks.isEmpty) const Text('Cadastre cuidados com frequência para criar lembretes recorrentes.')
          else ...tasks.map((task) {
            final overdue = task.isOverdue;
            final status = overdue ? 'Atrasado há ${task.overdueDays} dias' : task.isDueToday ? 'Vence hoje' : 'Próxima aplicação: ${_date(task.nextDueAt)}';
            return Container(
              margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: overdue ? const Color(0xFF4A2424) : AppColors.moss, borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(task.title, style: const TextStyle(fontWeight: FontWeight.w600))),
                  Checkbox(value: false, onChanged: (_) async {
                    final updatedTasks = current.careTasks.map((item) => item.id == task.id ? item.complete() : item).toList();
                    await ref.read(plantStoreProvider).update(current.copyWith(careTasks: updatedTasks));
                  }),
                ]),
                Text('A cada ${task.intervalDays} dias • $status', style: TextStyle(color: overdue ? AppColors.danger : AppColors.muted)),
                if (task.lastCompletedAt != null) Text('Última aplicação: ${_date(task.lastCompletedAt!)}', style: const TextStyle(fontSize: 12)),
                if (task.notes.isNotEmpty) Text(task.notes, style: const TextStyle(fontSize: 12)),
              ]),
            );
          }),
        ]))),
        FilledButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DiagnosisPage(plant: current))), icon: const Icon(Icons.auto_awesome), label: const Text('Analisar planta com Gemini')),
      ])),
    );
  }
}
