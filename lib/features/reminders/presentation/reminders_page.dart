import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../plants/data/plant_providers.dart';
import '../../plants/domain/plant.dart';
import '../../dashboard/presentation/plant_detail_page.dart';

class RemindersPage extends ConsumerWidget {
  const RemindersPage({super.key});

  String _date(DateTime date) => '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plants = ref.watch(plantStoreProvider).plants;
    final entries = <({Plant plant, PlantCareTask task})>[
      for (final plant in plants)
        for (final task in plant.careTasks.where((task) => !task.isCompleted && !task.isPaused)) (plant: plant, task: task),
    ]..sort((a, b) => a.task.nextDueAt.compareTo(b.task.nextDueAt));
    final overdue = entries.where((entry) => entry.task.isOverdue).length;
    final dueSoon = entries.where((entry) => !entry.task.isCompleted && !entry.task.isOverdue &&
      entry.task.nextDueAt.isBefore(DateTime.now().add(const Duration(days: 3)))).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Lembretes')),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        const Text('Cuidados programados', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _SummaryCard(label: 'Atrasados', value: '$overdue', color: AppColors.danger)),
          const SizedBox(width: 8),
          Expanded(child: _SummaryCard(label: 'Próximos', value: '$dueSoon', color: AppColors.amber)),
          const SizedBox(width: 8),
          Expanded(child: _SummaryCard(label: 'No total', value: '${entries.length}', color: AppColors.emerald)),
        ]),
        const SizedBox(height: 16),
        if (entries.isEmpty)
          const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('Nenhum cuidado recorrente cadastrado. Abra uma planta e adicione tarefas com frequência em dias.')))
        else ...entries.map((entry) {
          final task = entry.task;
          final late = task.isOverdue;
          final dueToday = task.isDueToday;
          return Card(
            color: late ? const Color(0xFF3F2222) : null,
            child: ListTile(
              leading: Icon(late ? Icons.warning_amber : task.category == 'Rega' ? Icons.water_drop : task.category == 'Adubação' ? Icons.science : task.category == 'Inspeção' ? Icons.search : Icons.eco, color: late ? AppColors.danger : task.category == 'Rega' ? Colors.lightBlue : task.category == 'Adubação' ? Colors.orange : AppColors.emerald),
              title: Text(task.title),
              subtitle: Text('${entry.plant.name} • a cada ${task.intervalDays} dias\n'
                '${task.isCompleted ? 'Concluído em ${task.lastCompletedAt == null ? 'data não informada' : _date(task.lastCompletedAt!)}' : late ? 'Atrasado há ${task.overdueDays} dias' : dueToday ? 'Vence hoje' : 'Próxima aplicação: ${_date(task.nextDueAt)}'}'),
              isThreeLine: true,
              trailing: Checkbox(
                value: task.isCompleted,
                activeColor: AppColors.emerald,
                checkColor: Colors.white,
                onChanged: (checked) async {
                  final updatedTasks = entry.plant.careTasks.map((item) {
                    if (item.id != task.id) return item;
                    return checked == true ? item.complete() : item.reopen();
                  }).toList();
                  await ref.read(plantStoreProvider).update(entry.plant.copyWith(careTasks: updatedTasks));
                },
              ),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantDetailPage(plant: entry.plant))),
            ),
          );
        }),
        const SizedBox(height: 12),
        const Text('Ao concluir um cuidado, a data da próxima aplicação é calculada automaticamente com base na frequência cadastrada. Se a data passar sem conclusão, ele aparece como atrasado.', style: TextStyle(color: AppColors.muted)),
      ]),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;
  @override
  Widget build(BuildContext context) => Card(child: Padding(
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
    child: Column(children: [
      Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
      Text(label, style: const TextStyle(fontSize: 12)),
    ]),
  ));
}
