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
    return DefaultTabController(length: 2, child: Scaffold(
      appBar: AppBar(title: const Text('Arquivo e lixeira'), bottom: const TabBar(tabs: [
        Tab(text: 'Arquivadas'), Tab(text: 'Lixeira'),
      ])),
      body: TabBarView(children: [
        archived.isEmpty ? const Center(child: Text('Nenhuma planta arquivada.')) : ListView(
          padding: const EdgeInsets.all(16),
          children: archived.map((plant) => Card(child: ListTile(
            leading: CircleAvatar(backgroundImage: plant.imagePath != null && File(plant.imagePath!).existsSync() ? FileImage(File(plant.imagePath!)) : null,
              child: plant.imagePath == null || !File(plant.imagePath!).existsSync() ? const Icon(Icons.local_florist) : null),
            title: Text(plant.name), subtitle: Text(plant.scientificName),
            trailing: IconButton(tooltip: 'Restaurar ao jardim', icon: const Icon(Icons.unarchive, color: AppColors.emerald),
              onPressed: () async {
                await ref.read(plantStoreProvider).restoreArchived(plant.id);
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${plant.name} restaurada ao jardim.')));
              }),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantDetailPage(plant: plant))),
          ))).toList(),
        ),
        store.deletedPlantIds.isEmpty ? const Center(child: Text('A lixeira está vazia.')) : ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Registros de exclusão. Por segurança, plantas excluídas não podem ser restauradas nem ter seu histórico acessado.'),
            ...store.deletedPlantIds.map((id) => ListTile(leading: const Icon(Icons.delete_outline, color: AppColors.muted),
              title: const Text('Planta excluída'), subtitle: Text('Identificador: $id'))),
          ],
        ),
      ]),
    ));
  }
}
