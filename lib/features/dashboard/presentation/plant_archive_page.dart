import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../plants/data/plant_providers.dart';
import '../../plants/domain/plant.dart';
import 'plant_detail_page.dart';

class PlantArchivePage extends ConsumerWidget {
  const PlantArchivePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(plantStoreProvider);
    final archived = store.plants.where((plant) => plant.isArchived).toList()
      ..sort((a, b) => (b.archivedAt ?? DateTime(2000)).compareTo(a.archivedAt ?? DateTime(2000)));
    final trashed = store.trashedPlants.toList()
      ..sort((a, b) => (b.createdAt ?? DateTime(2000)).compareTo(a.createdAt ?? DateTime(2000)));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Arquivo e lixeira'),
          bottom: TabBar(tabs: [
            Tab(text: 'Arquivadas (' + archived.length.toString() + ')'),
            Tab(text: 'Lixeira (' + trashed.length.toString() + ')'),
          ]),
        ),
        body: TabBarView(children: [
          _ArchivedPlantsList(plants: archived),
          _TrashedPlantsList(plants: trashed),
        ]),
      ),
    );
  }
}

class _ArchivedPlantsList extends ConsumerWidget {
  const _ArchivedPlantsList({required this.plants});
  final List<Plant> plants;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (plants.isEmpty) {
      return const _EmptyState(
        icon: Icons.archive_outlined,
        title: 'Nenhuma planta arquivada',
        message: 'As plantas arquivadas ficam guardadas aqui e podem voltar ao jardim quando quiser.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: plants.length,
      itemBuilder: (context, index) {
        final plant = plants[index];
        return Card(child: ListTile(
          leading: _PlantAvatar(plant: plant),
          title: Text(plant.name),
          subtitle: Text('Arquivada em ' + _date(plant.archivedAt)),
          trailing: IconButton(
            tooltip: 'Restaurar ao jardim',
            icon: const Icon(Icons.unarchive, color: AppColors.emerald),
            onPressed: () async {
              await ref.read(plantStoreProvider).restoreArchived(plant.id);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(plant.name + ' voltou ao jardim.')));
            },
          ),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantDetailPage(plant: plant))),
        ));
      },
    );
  }
}

class _TrashedPlantsList extends ConsumerWidget {
  const _TrashedPlantsList({required this.plants});
  final List<Plant> plants;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (plants.isEmpty) {
      return const _EmptyState(
        icon: Icons.delete_outline,
        title: 'A lixeira está vazia',
        message: 'Quando você excluir uma planta, ela aparecerá aqui. Será possível restaurá-la ou removê-la permanentemente.',
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Card(child: Padding(
          padding: EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.info_outline, color: AppColors.amber),
            SizedBox(width: 10),
            Expanded(child: Text('As plantas ficam na lixeira com fotos, tarefas e diário preservados. A exclusão permanente não pode ser desfeita.')),
          ]),
        )),
        const SizedBox(height: 8),
        ...plants.map((plant) => Card(child: ListTile(
          leading: _PlantAvatar(plant: plant),
          title: Text(plant.name),
          subtitle: Text(plant.scientificName + '\n' + plant.careTasks.length.toString() + ' cuidados • ' + plant.diaryEntries.length.toString() + ' registros no diário'),
          isThreeLine: true,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantDetailPage(plant: plant))),
          trailing: PopupMenuButton<String>(
            tooltip: 'Ações da planta',
            onSelected: (action) async {
              if (action == 'restore') {
                await ref.read(plantStoreProvider).restoreDeleted(plant.id);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(plant.name + ' restaurada ao jardim.')));
              } else if (action == 'delete') {
                final confirmed = await _confirmPermanentDelete(context, plant);
                if (!confirmed || !context.mounted) return;
                await ref.read(plantStoreProvider).permanentlyDelete(plant.id);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(plant.name + ' excluída permanentemente.')));
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'restore', child: ListTile(dense: true, leading: Icon(Icons.restore), title: Text('Restaurar'))),
              PopupMenuItem(value: 'delete', child: ListTile(dense: true, leading: Icon(Icons.delete_forever, color: AppColors.danger), title: Text('Excluir permanentemente'))),
            ],
          ),
        ))),
      ],
    );
  }
}

Future<bool> _confirmPermanentDelete(BuildContext context, Plant plant) async {
  return await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Excluir permanentemente?'),
      content: Text('“' + plant.name + '” e seus dados armazenados na lixeira serão removidos deste dispositivo. Esta ação não pode ser desfeita.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Excluir'),
        ),
      ],
    ),
  ) ?? false;
}

class _PlantAvatar extends StatelessWidget {
  const _PlantAvatar({required this.plant});
  final Plant plant;

  @override
  Widget build(BuildContext context) {
    final path = plant.imagePath;
    final hasPhoto = path != null && File(path).existsSync();
    return CircleAvatar(
      backgroundImage: hasPhoto ? FileImage(File(path!)) : null,
      child: hasPhoto ? null : const Icon(Icons.local_florist),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 54, color: AppColors.muted),
        const SizedBox(height: 14),
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
      ]),
    ),
  );
}

String _date(DateTime? value) {
  if (value == null) return 'data desconhecida';
  final day = value.day.toString().padLeft(2, '0');
  final month = value.month.toString().padLeft(2, '0');
  return day + '/' + month + '/' + value.year.toString();
}
