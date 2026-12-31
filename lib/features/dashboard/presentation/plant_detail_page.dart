import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../plants/domain/plant.dart';
import '../../plants/data/plant_providers.dart';
import 'edit_plant_page.dart';
import 'plant_photo_comparison_page.dart';
import '../../diagnosis/presentation/diagnosis_page.dart';
import '../../diagnosis/data/plant_analysis_history.dart';
import '../../diagnosis/domain/plant_analysis.dart';

class PlantDetailPage extends ConsumerWidget {
  const PlantDetailPage({super.key, required this.plant});
  final Plant plant;

  Color _healthColor(int value) => value < 35 ? AppColors.danger : value < 70 ? AppColors.amber : AppColors.emerald;
  String _date(DateTime value) => '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  Future<void> _editCare(BuildContext context, WidgetRef ref, Plant current, {PlantCareTask? existing}) async {
    final title = TextEditingController(text: existing?.title ?? '');
    final interval = TextEditingController(text: (existing?.intervalDays ?? 7).toString());
    final notes = TextEditingController(text: existing?.notes ?? '');
    final details = TextEditingController(text: existing?.customDetails ?? '');
    var category = existing?.category ?? 'Rega';
    const categories = ['Rega', 'Adubação', 'Poda', 'Replantio', 'Pulverização', 'Rotação do vaso', 'Limpeza das folhas', 'Inspeção', 'Outro'];
    var plannedStart = existing?.plannedStartAt ?? existing?.nextDueAt ?? DateTime.now();
    var recurring = existing?.isRecurring ?? true;
    final accepted = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: Text(existing == null ? 'Adicionar cuidado' : 'Editar cuidado'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            value: category,
            decoration: const InputDecoration(labelText: 'Tipo de cuidado'),
            items: categories.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: (value) { if (value != null) setDialogState(() => category = value); },
          ),
          TextField(controller: details, decoration: const InputDecoration(labelText: 'Detalhamento (opcional)')),
          TextField(controller: title, decoration: const InputDecoration(labelText: 'Título do cuidado')),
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
      if ((title.text.trim().isEmpty && category == 'Outro' && details.text.trim().isEmpty) || days == null || days < 1 || days > 3650) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Informe um cuidado e uma frequência entre 1 e 3650 dias.')));
      } else {
        final task = PlantCareTask(
          id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
          title: title.text.trim().isEmpty ? category : title.text.trim(),
          category: category,
          customDetails: details.text.trim(),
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
    details.dispose();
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
        title: const Text('Detalhes da planta'),
        actions: [
          IconButton(tooltip: 'Arquivar planta', onPressed: () async {
            final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
              title: const Text('Arquivar planta?'),
              content: const Text('A planta sairá do jardim principal, mas todo o histórico será preservado e poderá ser restaurado.'),
              actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Arquivar'))],
            ));
            if (ok == true) { await ref.read(plantStoreProvider).archive(current.id); if (context.mounted) Navigator.pop(context); }
          }, icon: const Icon(Icons.archive_outlined)),
          IconButton(tooltip: 'Excluir planta', onPressed: () async {
            final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
              title: const Text('Excluir planta?'), content: Text('Deseja remover "${current.name}" deste dispositivo?'),
              actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir'))],
            ));
            if (confirmed == true) { await ref.read(plantStoreProvider).remove(current.id); if (context.mounted) Navigator.pop(context); }
          }, icon: const Icon(Icons.delete_outline)),
          PopupMenuButton<String>(
            tooltip: 'Mais opções',
            onSelected: (value) async {
              if (value == 'split') {
                final created = await ref.read(plantStoreProvider).splitPlant(current.id);
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Nova planta criada: ${created.name}')));
              }
            },
            itemBuilder: (_) => const [PopupMenuItem(value: 'split', child: ListTile(leading: Icon(Icons.call_split), title: Text('Dividir planta (+2)')))],
          ),
          IconButton(tooltip: 'Editar planta', onPressed: () async {
            final updated = await Navigator.push<Plant>(context, MaterialPageRoute(builder: (_) => EditPlantPage(plant: current)));
            if (updated != null) await ref.read(plantStoreProvider).update(updated);
          }, icon: const Icon(Icons.edit)),
        ],
      ),
      body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(18,18,18,32), children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                current.name,
                softWrap: true,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  height: 1.15,
                ),
              ),
              if (current.scientificName.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  current.scientificName,
                  softWrap: true,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        ),
        ClipRRect(borderRadius: BorderRadius.circular(18), child: SizedBox(height: 210, child: current.imagePath != null && File(current.imagePath!).existsSync()
          ? Image.file(File(current.imagePath!), fit: BoxFit.cover, width: double.infinity)
          : const ColoredBox(color: AppColors.moss, child: Center(child: Icon(Icons.local_florist, color: AppColors.emerald, size: 80))))),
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
          Text('Frutífera: ${current.isFruitBearing ? 'Sim' : 'Não'}'),
          if (current.isFruitBearing) ...[
            Text('Início da frutificação: ${_formatPlantMonths(current.fruitingMonths)}'),
            Text('Colheita: ${_formatPlantMonths(current.harvestMonths)}'),
          ],
        ]))),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(child: Text('Fotos e evolução', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            if (photos.length >= 2)
              IconButton(
                tooltip: 'Comparar fotos',
                onPressed: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => PlantPhotoComparisonPage(photos: photos),
                )),
                icon: const Icon(Icons.compare),
              ),
            TextButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DiagnosisPage(plant: current))), icon: const Icon(Icons.add_a_photo), label: const Text('Verificação rápida de saúde')),
          ]),
          if (photos.isEmpty) const Text('Nenhuma foto cadastrada.')
          else SizedBox(height: 90, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: photos.length, separatorBuilder: (_, __) => const SizedBox(width: 8), itemBuilder: (_, i) {
            final path = photos[i];
            return ClipRRect(borderRadius: BorderRadius.circular(10), child: path.isNotEmpty && File(path).existsSync() ? Image.file(File(path), width: 100, height: 90, fit: BoxFit.cover) : const SizedBox(width: 100, child: Icon(Icons.broken_image)));
          })),
        ]))),
        _PlantDiaryCard(plant: current),
        _PlantAnalysisHistoryCard(plantId: current.id),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(child: Text('Cronograma de cuidados', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            IconButton(onPressed: () => _editCare(context, ref, current), icon: const Icon(Icons.add_circle, color: AppColors.emerald), tooltip: 'Adicionar cuidado'),
          ]),
          if (tasks.isEmpty) const Text('Cadastre cuidados com frequência para criar lembretes recorrentes.')
          else ...tasks.map((task) {
            final overdue = task.isOverdue;
            final completed = task.isCompleted;
            final status = task.isPaused
                ? 'Pausado'
                : completed
                    ? (task.isRecurring
                        ? 'Concluído • próxima: ${_date(task.nextDueAt)}'
                        : 'Concluído')
                    : overdue
                        ? 'Atrasado há ${task.overdueDays} ${task.overdueDays == 1 ? 'dia' : 'dias'}'
                        : task.isDueToday
                            ? 'Vence hoje'
                            : 'Próxima aplicação: ${_date(task.nextDueAt)}';
            final accent = task.isPaused
                ? AppColors.muted
                : completed
                    ? AppColors.emerald
                    : overdue
                        ? AppColors.danger
                        : AppColors.muted;
            return Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: task.isPaused
                    ? AppColors.muted.withValues(alpha: .10)
                    : completed
                        ? AppColors.emerald.withValues(alpha: .16)
                        : overdue
                            ? const Color(0xFF4A2424)
                            : AppColors.moss,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: task.isPaused
                      ? AppColors.muted.withValues(alpha: .30)
                      : completed
                          ? AppColors.emerald.withValues(alpha: .22)
                          : overdue
                              ? AppColors.danger.withValues(alpha: .24)
                              : Colors.white.withValues(alpha: .04),
                ),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(_careIcon(task.category, task.title), color: accent, size: 21),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      task.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: completed ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Ações do cuidado',
                    onSelected: (action) {
                      if (action == 'edit') _editCare(context, ref, current, existing: task);
                      if (action == 'undo') {
                        final updated = current.careTasks.map((item) => item.id == task.id ? item.reopen() : item).toList();
                        ref.read(plantStoreProvider).update(current.copyWith(careTasks: updated));
                      }
                      if (action == 'delete') _deleteCare(context, ref, current, task);
                      if (action == 'pause' || action == 'resume') {
                        final updated = current.careTasks.map((item) => item.id != task.id ? item : action == 'pause' ? item.pause() : item.resume()).toList();
                        ref.read(plantStoreProvider).update(current.copyWith(careTasks: updated));
                      }
                      if (action.startsWith('snooze')) {
                        final days = int.parse(action.substring('snooze'.length));
                        final updated = current.careTasks.map((item) => item.id != task.id ? item : item.postpone(Duration(days: days))).toList();
                        ref.read(plantStoreProvider).update(current.copyWith(careTasks: updated));
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'edit', child: ListTile(leading: Icon(Icons.edit), title: Text('Editar'))),
                      if (task.lastCompletedAt != null && task.previousDueAt != null) const PopupMenuItem(value: 'undo', child: ListTile(leading: Icon(Icons.undo), title: Text('Desfazer conclusão'))),
                      PopupMenuItem(value: task.isPaused ? 'resume' : 'pause', child: ListTile(leading: Icon(task.isPaused ? Icons.play_arrow : Icons.pause), title: Text(task.isPaused ? 'Retomar' : 'Pausar'))),
                      const PopupMenuItem(value: 'snooze1', child: ListTile(leading: Icon(Icons.snooze), title: Text('Adiar 1 dia'))),
                      const PopupMenuItem(value: 'snooze3', child: ListTile(leading: Icon(Icons.calendar_today), title: Text('Adiar 3 dias'))),
                      const PopupMenuItem(value: 'snooze7', child: ListTile(leading: Icon(Icons.event), title: Text('Adiar 1 semana'))),
                      const PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete_outline), title: Text('Excluir'))),
                    ],
                  ),
                ]),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  _CareStatusPill(
                    label: status,
                    icon: task.isPaused
                        ? Icons.pause_circle_filled
                        : completed
                            ? Icons.check_circle
                            : overdue
                                ? Icons.warning_amber_rounded
                                : task.isDueToday
                                    ? Icons.today
                                    : Icons.event,
                    color: accent,
                    filled: completed || overdue || task.isPaused,
                  ),
                  _CareStatusPill(
                    label: task.isRecurring ? 'A cada ${task.intervalDays} dias' : 'Cuidado pontual',
                    icon: task.isRecurring ? Icons.repeat : Icons.push_pin_outlined,
                    color: AppColors.muted,
                    filled: false,
                  ),
                ]),
                if (task.lastCompletedAt != null) ...[
                  const SizedBox(height: 7),
                  Text('Última aplicação: ${_date(task.lastCompletedAt!)}', style: const TextStyle(fontSize: 12)),
                ],
                if (task.customDetails.isNotEmpty) Text(task.customDetails, style: const TextStyle(fontSize: 12)),
                if (task.notes.isNotEmpty) Text(task.notes, style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 10),
                if (task.isPaused)
                  _CareStatusPill(label: 'Pausado', icon: Icons.pause, color: AppColors.danger, filled: false)
                else if (completed)
                  FilledButton.icon(
                    onPressed: null,
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Feito'),
                    style: FilledButton.styleFrom(
                      disabledBackgroundColor: AppColors.emerald.withValues(alpha: .82),
                      disabledForegroundColor: Colors.black87,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 10),
                    ),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: () async {
                      final now = DateTime.now();
                      final updatedTasks = current.careTasks.map((item) => item.id != task.id ? item : item.complete(now)).toList();
                      final diary = [
                        PlantDiaryEntry(
                          id: now.microsecondsSinceEpoch.toString(),
                          title: task.title,
                          category: task.category,
                          occurredAt: now,
                          note: task.customDetails.isEmpty ? task.notes : task.customDetails,
                        ),
                        ...current.diaryEntries,
                      ];
                      await ref.read(plantStoreProvider).update(current.copyWith(careTasks: updatedTasks, diaryEntries: diary));
                    },
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Marcar como feito'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.emerald,
                      side: BorderSide(color: AppColors.emerald.withValues(alpha: .55)),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 10),
                    ),
                  ),
              ]),
            );
          })
        ]))),
        FilledButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DiagnosisPage(plant: current))), icon: const Icon(Icons.auto_awesome), label: const Text('Analisar planta com Gemini')),
      ])),
    );
  }
}



class _CareStatusPill extends StatelessWidget {
  const _CareStatusPill({
    required this.label,
    required this.icon,
    required this.color,
    required this.filled,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: filled ? color.withValues(alpha: .14) : Colors.transparent,
        border: Border.all(color: color.withValues(alpha: .48)),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

IconData _careIcon(String category, String title) {
  final value = '$category $title'.toLowerCase();
  if (value.contains('rega') || value.contains('água') || value.contains('irrig')) return Icons.water_drop_outlined;
  if (value.contains('adub') || value.contains('fertiliz')) return Icons.science_outlined;
  if (value.contains('pod') || value.contains('corte')) return Icons.content_cut;
  if (value.contains('prag') || value.contains('fung') || value.contains('inset')) return Icons.pest_control_outlined;
  if (value.contains('sol') || value.contains('luz')) return Icons.wb_sunny_outlined;
  if (value.contains('transplant') || value.contains('vaso')) return Icons.yard_outlined;
  return Icons.eco_outlined;
}

class _PlantDiaryCard extends StatelessWidget {
  const _PlantDiaryCard({required this.plant});
  final Plant plant;

  @override
  Widget build(BuildContext context) {
    final entries = [...plant.diaryEntries]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    final visible = entries.take(3).toList();
    return Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('Diário da planta', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _PlantDiaryPage(plant: plant))), child: Text('Ver tudo (${entries.length})')),
        ]),
        if (visible.isEmpty) const Text('As atividades concluídas aparecerão aqui.')
        else ...visible.map((entry) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(_diaryIcon(entry.category), color: _diaryColor(entry.category)),
          title: Text(entry.title),
          subtitle: Text('${entry.category} • ${entry.occurredAt.day.toString().padLeft(2, '0')}/${entry.occurredAt.month.toString().padLeft(2, '0')}/${entry.occurredAt.year}${entry.note.isEmpty ? '' : ' • ${entry.note}'}'),
        )),
      ],
    )));
  }
}

class _PlantDiaryPage extends ConsumerWidget {
  const _PlantDiaryPage({required this.plant});
  final Plant plant;

  Future<void> _editEntry(BuildContext context, WidgetRef ref, Plant current, PlantDiaryEntry entry) async {
    final note = TextEditingController(text: entry.note);
    var date = entry.occurredAt;
    final accepted = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setState) => AlertDialog(
      title: const Text('Editar registro'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const Icon(Icons.calendar_month), title: const Text('Data do cuidado'), subtitle: Text(_date(date)), onTap: () async {
          final picked = await showDatePicker(context: ctx, initialDate: date, firstDate: DateTime(2000), lastDate: DateTime.now().add(const Duration(days: 3650)));
          if (picked != null) setState(() => date = picked);
        }),
        TextField(controller: note, maxLines: 3, decoration: const InputDecoration(labelText: 'Nota')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Salvar'))],
    )));
    if (accepted == true) {
      final updated = current.diaryEntries.map((item) => item.id == entry.id ? item.copyWith(occurredAt: date, note: note.text.trim()) : item).toList();
      await ref.read(plantStoreProvider).update(current.copyWith(diaryEntries: updated));
    }
    note.dispose();
  }

  Future<void> _deleteEntry(BuildContext context, WidgetRef ref, Plant current, PlantDiaryEntry entry) async {
    final accepted = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Excluir registro?'), content: Text('Remover "${entry.title}" do diário?'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir'))],
    ));
    if (accepted == true) await ref.read(plantStoreProvider).update(current.copyWith(diaryEntries: current.diaryEntries.where((item) => item.id != entry.id).toList()));
  }

  String _date(DateTime value) => '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(plantStoreProvider).plants.firstWhere((item) => item.id == plant.id, orElse: () => plant);
    final entries = [...current.diaryEntries]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return Scaffold(appBar: AppBar(title: const Text('Diário da planta')), body: ListView(
      padding: const EdgeInsets.all(16),
      children: entries.map((entry) => Card(child: ListTile(
        leading: Icon(_diaryIcon(entry.category), color: _diaryColor(entry.category)),
        title: Text(entry.title), subtitle: Text('${entry.category} • ${_date(entry.occurredAt)}\n${entry.note}'),
        trailing: PopupMenuButton<String>(
          onSelected: (action) => action == 'edit' ? _editEntry(context, ref, current, entry) : _deleteEntry(context, ref, current, entry),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Editar data / nota')),
            PopupMenuItem(value: 'delete', child: Text('Excluir registro')),
          ],
        ),
      ))).toList(),
    ));
  }
}

IconData _diaryIcon(String category) => switch (category) {
  'Rega' => Icons.water_drop, 'Adubação' => Icons.science, 'Poda' => Icons.content_cut,
  'Inspeção' => Icons.search, 'Pulverização' => Icons.opacity, 'Limpeza das folhas' => Icons.cleaning_services,
  'Rotação do vaso' => Icons.rotate_right, _ => Icons.eco,
};
Color _diaryColor(String category) => switch (category) {
  'Rega' => Colors.lightBlue, 'Adubação' => Colors.orange, 'Inspeção' => Colors.purple,
  'Poda' => Colors.green, 'Pulverização' => Colors.amber, _ => AppColors.emerald,
};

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


String _formatPlantMonths(List<int> months) {
  const names = ['Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun', 'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez'];
  if (months.isEmpty) return 'Não informado';
  return months.where((month) => month >= 1 && month <= 12).map((month) => names[month - 1]).join(', ');
}
