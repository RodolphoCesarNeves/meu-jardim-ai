import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../plants/domain/plant.dart';
import '../../plants/data/plant_providers.dart';
import 'edit_plant_page.dart';
import '../../diagnosis/presentation/diagnosis_page.dart';
import '../../diagnosis/data/plant_analysis_history.dart';
import '../../diagnosis/domain/plant_analysis.dart';

class PlantDetailPage extends ConsumerWidget {
  const PlantDetailPage({super.key, required this.plant});
  final Plant plant;

  String _formatMonths(List<int> months) {
    const names = ['Jan','Fev','Mar','Abr','Mai','Jun','Jul','Ago','Set','Out','Nov','Dez'];
    return months.isEmpty ? 'Não informado' : months.map((month) => names[month - 1]).join(', ');
  }

  Color _healthColor(int value) => value < 35 ? AppColors.danger : value < 70 ? AppColors.amber : AppColors.emerald;
  String _date(DateTime value) => '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  Future<void> _editCare(BuildContext context, WidgetRef ref, Plant current, {PlantCareTask? existing}) async {
    final title = TextEditingController(text: existing?.title ?? '');
    final interval = TextEditingController(text: (existing?.intervalDays ?? 7).toString());
    final notes = TextEditingController(text: existing?.notes ?? '');
    var plannedStart = existing?.plannedStartAt ?? existing?.nextDueAt ?? DateTime.now();
    var recurring = existing?.isRecurring ?? true;
    final accepted = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: Text(existing == null ? 'Adicionar cuidado' : 'Editar cuidado'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'Cuidado (ex.: regar, inspecionar)')),
          TextField(controller: interval, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Repetir a cada quantos dias?')),
          TextField(controller: notes, maxLines: 2, decoration: const InputDecoration(labelText: 'Observações (opcional)')),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Cuidado recorrente'),
            value: recurring,
            onChanged: (value) => setDialogState(() => recurring = value),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_month),
            title: const Text('Data inicial do planejamento'),
            subtitle: Text(_date(plannedStart)),
            onTap: () async {
              final picked = await showDatePicker(
                context: ctx,
                initialDate: plannedStart,
                firstDate: DateTime(2000),
                lastDate: DateTime.now().add(const Duration(days: 3650)),
              );
              if (picked != null) setDialogState(() => plannedStart = picked);
            },
          ),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(existing == null ? 'Adicionar' : 'Salvar')),
        ],
      ),
    ));
    if (accepted == true) {
      final days = int.tryParse(interval.text.trim());
      if (title.text.trim().isEmpty || days == null || days < 1 || days > 3650) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Informe um cuidado e uma frequência entre 1 e 3650 dias.')));
      } else {
        final task = PlantCareTask(
          id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
          title: title.text.trim(),
          intervalDays: days,
          nextDueAt: existing == null ? plannedStart : (existing.isCompleted ? existing.nextDueAt : plannedStart),
          plannedStartAt: plannedStart,
          lastCompletedAt: existing?.lastCompletedAt,
          previousDueAt: existing?.previousDueAt,
          isCompleted: existing?.isCompleted ?? false,
          isRecurring: recurring,
          notes: notes.text.trim(),
        );
        final tasks = [...current.careTasks];
        final index = tasks.indexWhere((item) => item.id == task.id);
        if (index < 0) {
          tasks.add(task);
        } else {
          tasks[index] = task;
        }
        await ref.read(plantStoreProvider).update(current.copyWith(careTasks: tasks));
      }
    }
    title.dispose();
    interval.dispose();
    notes.dispose();
  }

  Future<void> _deleteCare(BuildContext context, WidgetRef ref, Plant current, PlantCareTask task) async {
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Excluir cuidado?'),
      content: Text('Deseja excluir "${task.title}" do cronograma?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir')),
      ],
    ));
    if (confirmed == true) {
      await ref.read(plantStoreProvider).update(current.copyWith(
        careTasks: current.careTasks.where((item) => item.id != task.id).toList(),
      ));
    }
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
          Text('Planta frutífera: ${current.isFruitBearing ? 'Sim' : 'Não'}'),
          if (current.isFruitBearing) ...[
            Text('Início da frutificação: ${_formatMonths(current.fruitingMonths)}'),
            Text('Meses de colheita: ${_formatMonths(current.harvestMonths)}'),
          ],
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
        _PlantAnalysisHistoryCard(plantId: current.id),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(child: Text('Cronograma de cuidados', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            IconButton(onPressed: () => _editCare(context, ref, current), icon: const Icon(Icons.add_circle, color: AppColors.emerald), tooltip: 'Adicionar cuidado'),
          ]),
          if (tasks.isEmpty) const Text('Cadastre cuidados com frequência para criar lembretes recorrentes.')
          else ...tasks.map((task) {
            final overdue = task.isOverdue;
            final status = task.isCompleted ? 'Concluído' : overdue ? 'Atrasado há ${task.overdueDays} dias' : task.isDueToday ? 'Vence hoje' : 'Próxima aplicação: ${_date(task.nextDueAt)}';
            return Container(
              margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: task.isCompleted ? AppColors.emerald.withValues(alpha: .14) : overdue ? const Color(0xFF4A2424) : AppColors.moss, borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(task.title, style: TextStyle(fontWeight: FontWeight.w600, decoration: task.isCompleted ? TextDecoration.lineThrough : null))),
                  Checkbox(
                    value: task.isCompleted,
                    activeColor: AppColors.emerald,
                    checkColor: Colors.white,
                    onChanged: (checked) async {
                      final updatedTasks = current.careTasks.map((item) {
                        if (item.id != task.id) return item;
                        return checked == true ? item.complete() : item.reopen();
                      }).toList();
                      await ref.read(plantStoreProvider).update(current.copyWith(careTasks: updatedTasks));
                    },
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Ações do cuidado',
                    onSelected: (action) {
                      if (action == 'edit') _editCare(context, ref, current, existing: task);
                      if (action == 'delete') _deleteCare(context, ref, current, task);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: ListTile(leading: Icon(Icons.edit), title: Text('Editar'))),
                      PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete_outline), title: Text('Excluir'))),
                    ],
                  ),
                ]),
                Text('${task.isRecurring ? 'A cada ${task.intervalDays} dias' : 'Cuidado pontual'} • $status', style: TextStyle(color: overdue ? AppColors.danger : task.isCompleted ? AppColors.emerald : AppColors.muted)),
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


class _PlantAnalysisHistoryCard extends StatelessWidget {
  const _PlantAnalysisHistoryCard({required this.plantId});
  final String plantId;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<PlantAnalysis>>(
    future: PlantAnalysisHistory().load(plantId),
    builder: (context, snapshot) {
      final items = snapshot.data ?? const <PlantAnalysis>[];
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Relatórios e observações da IA', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            if (snapshot.connectionState == ConnectionState.waiting)
              const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator()))
            else if (items.isEmpty)
              const Text('Ainda não há relatórios salvos. Use “Nova foto / análise” para registrar o primeiro diagnóstico.')
            else ...items.map((item) => ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('${item.commonName} • saúde ${item.healthScore}%'),
              subtitle: Text('${_formatDate(item.createdAt)} • confiança ${item.identificationConfidence}%'),
              children: [
                _reportList('Sinais observados', item.observedSigns),
                _reportList('Possíveis problemas', item.possibleIssues),
                _reportList('Cuidados e recomendações', item.careRecommendations),
                Align(alignment: Alignment.centerLeft, child: Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 12),
                  child: Text(item.uncertainty, style: const TextStyle(color: AppColors.muted)),
                )),
              ],
            )),
          ]),
        ),
      );
    },
  );

  String _formatDate(DateTime value) => '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  Widget _reportList(String title, List<String> values) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      if (values.isEmpty) const Text('Nenhum item registrado.')
      else ...values.map((value) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('• '),
          Expanded(child: Text(value)),
        ]),
      )),
    ]),
  );
}
