import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../plants/data/plant_providers.dart';
import '../../plants/domain/plant.dart';
import '../../dashboard/presentation/plant_detail_page.dart';

enum _ReminderFilter { all, overdue, today, nextSevenDays }

class RemindersPage extends ConsumerStatefulWidget {
  const RemindersPage({super.key});

  @override
  ConsumerState<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends ConsumerState<RemindersPage> {
  _ReminderFilter _filter = _ReminderFilter.all;
  String _query = '';

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  bool _matchesFilter(PlantCareTask task, DateTime now) {
    switch (_filter) {
      case _ReminderFilter.all:
        return true;
      case _ReminderFilter.overdue:
        return task.isOverdue;
      case _ReminderFilter.today:
        return task.isDueToday;
      case _ReminderFilter.nextSevenDays:
        final today = DateTime(now.year, now.month, now.day);
        final due = DateTime(task.nextDueAt.year, task.nextDueAt.month, task.nextDueAt.day);
        return !task.isOverdue && !task.isDueToday &&
            !due.isBefore(today) && due.isBefore(today.add(const Duration(days: 8)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final plants = ref.watch(plantStoreProvider).plants;
    final now = DateTime.now();
    final entries = <({Plant plant, PlantCareTask task})>[
      for (final plant in plants)
        for (final task in plant.careTasks.where((task) => !task.isCompleted && !task.isPaused))
          (plant: plant, task: task),
    ]..sort((a, b) => a.task.nextDueAt.compareTo(b.task.nextDueAt));
    final overdue = entries.where((entry) => entry.task.isOverdue).length;
    final dueToday = entries.where((entry) => entry.task.isDueToday).length;
    final dueSoon = entries.where((entry) =>
      !entry.task.isOverdue && !entry.task.isDueToday &&
      !DateTime(entry.task.nextDueAt.year, entry.task.nextDueAt.month, entry.task.nextDueAt.day)
          .isAfter(DateTime(now.year, now.month, now.day).add(const Duration(days: 7)))).length;
    final normalizedQuery = _query.trim().toLowerCase();
    final visibleEntries = entries.where((entry) {
      final matchesText = normalizedQuery.isEmpty ||
          entry.task.title.toLowerCase().contains(normalizedQuery) ||
          entry.task.category.toLowerCase().contains(normalizedQuery) ||
          entry.plant.name.toLowerCase().contains(normalizedQuery);
      return matchesText && _matchesFilter(entry.task, now);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Lembretes')),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        const Text('Cuidados programados',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _SummaryCard(label: 'Atrasados', value: '$overdue', color: AppColors.danger)),
          const SizedBox(width: 8),
          Expanded(child: _SummaryCard(label: 'Hoje', value: '$dueToday', color: AppColors.amber)),
          const SizedBox(width: 8),
          Expanded(child: _SummaryCard(label: 'Próximos 7 dias', value: '$dueSoon', color: AppColors.emerald)),
        ]),
        const SizedBox(height: 16),
        TextField(
          key: const Key('reminders_search'),
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            hintText: 'Buscar por cuidado ou planta',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _query.isEmpty ? null : IconButton(
              tooltip: 'Limpar busca',
              onPressed: () => setState(() => _query = ''),
              icon: const Icon(Icons.close),
            ),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<_ReminderFilter>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: _ReminderFilter.all, label: Text('Todos')),
              ButtonSegment(value: _ReminderFilter.overdue, label: Text('Atrasados')),
              ButtonSegment(value: _ReminderFilter.today, label: Text('Hoje')),
              ButtonSegment(value: _ReminderFilter.nextSevenDays, label: Text('7 dias')),
            ],
            selected: {_filter},
            onSelectionChanged: (selection) => setState(() => _filter = selection.first),
          ),
        ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          const Card(child: Padding(
            padding: EdgeInsets.all(18),
            child: Text('Nenhum cuidado recorrente cadastrado. Abra uma planta e adicione tarefas com frequência em dias.'),
          ))
        else if (visibleEntries.isEmpty)
          const Card(child: Padding(
            padding: EdgeInsets.all(18),
            child: Text('Nenhum cuidado encontrado com os filtros atuais. Tente outra busca ou selecione Todos.'),
          ))
        else ...visibleEntries.map((entry) {
          final task = entry.task;
          final late = task.isOverdue;
          final dueToday = task.isDueToday;
          return Card(
            color: late ? const Color(0xFF3F2222) : null,
            child: ListTile(
              leading: Icon(
                late ? Icons.warning_amber : task.category == 'Rega'
                    ? Icons.water_drop : task.category == 'Adubação'
                    ? Icons.science : task.category == 'Inspeção'
                    ? Icons.search : Icons.eco,
                color: late ? AppColors.danger : task.category == 'Rega'
                    ? Colors.lightBlue : task.category == 'Adubação'
                    ? Colors.orange : AppColors.emerald,
              ),
              title: Text(task.title),
              subtitle: Text('${entry.plant.name} • a cada ${task.intervalDays} dias\n'
                '${late ? 'Atrasado há ${task.overdueDays} dias' : dueToday ? 'Vence hoje' : 'Próxima aplicação: ${_date(task.nextDueAt)}'}'),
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
                  await ref.read(plantStoreProvider).update(
                    entry.plant.copyWith(careTasks: updatedTasks),
                  );
                },
              ),
              onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => PlantDetailPage(plant: entry.plant))),
            ),
          );
        }),
        const SizedBox(height: 12),
        const Text(
          'Ao concluir um cuidado, a data da próxima aplicação é calculada automaticamente com base na frequência cadastrada. Use a busca e os filtros para localizar rapidamente os cuidados que precisam de atenção.',
          style: TextStyle(color: AppColors.muted),
        ),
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
