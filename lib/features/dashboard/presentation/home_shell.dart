import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../plants/data/plant_providers.dart';
import '../../plants/domain/plant.dart';
import '../../reminders/presentation/reminders_page.dart';
import 'plant_detail_page.dart';
import 'add_plant_page.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}
class _HomeShellState extends ConsumerState<HomeShell> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final store = ref.watch(plantStoreProvider);
    final pages = [
      DashboardPage(plants: store.plants, loading: store.isLoading, error: store.error),
      PlantsPage(plants: store.plants, loading: store.isLoading),
      const RemindersPage(),
      const SettingsPage(),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: index, children: pages)),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.emerald,
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddPlantPage())),
        child: const Icon(Icons.camera_alt, color: Colors.black),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => index = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.grid_view), label: 'Painel'),
          NavigationDestination(icon: Icon(Icons.local_florist), label: 'Plantas'),
          NavigationDestination(icon: Icon(Icons.notifications), label: 'Lembretes'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Config.'),
        ],
      ),
    );
  }
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.plants, required this.loading, this.error});
  final List<Plant> plants;
  final bool loading;
  final String? error;
  @override
  Widget build(BuildContext context) {
    final overdue = plants.fold<int>(0, (sum, plant) => sum + plant.careTasks.where((task) => task.isOverdue).length);
    return ListView(padding: const EdgeInsets.all(18), children: [
      const Text('MEU JARDIM', style: TextStyle(color: AppColors.muted, letterSpacing: 2)),
      const Text('Seu espaço verde', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: AppColors.amber))),
      const SizedBox(height: 16),
      if (loading) const LinearProgressIndicator(),
      if (!loading) Card(color: const Color(0xFF3A2A1B), child: ListTile(
        leading: const Icon(Icons.warning_amber, color: AppColors.amber),
        title: Text('$overdue cuidados atrasados'),
        subtitle: const Text('Contagem baseada nas datas dos cuidados cadastrados.'),
      )),
      const SizedBox(height: 18),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('Meu Jardim', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantsPage(plants: plants, loading: loading))), child: const Text('Ver tudo')),
      ]),
      SizedBox(
        height: 270,
        child: loading ? const Center(child: CircularProgressIndicator())
            : plants.isEmpty ? const Center(child: Text('Nenhuma planta cadastrada.'))
            : ListView.separated(
              scrollDirection: Axis.horizontal, itemCount: plants.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                if (i == plants.length) return SizedBox(width: 145, child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddPlantPage())),
                  icon: const Icon(Icons.add), label: const Text('Adicionar'),
                ));
                final plant = plants[i];
                final photo = plant.imagePath;
                final healthColor = _healthColor(plant.health);
                return SizedBox(width: 205, child: Card(child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantDetailPage(plant: plant))),
                  child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(
                      height: 105, width: double.infinity,
                      child: photo != null && File(photo).existsSync()
                        ? Image.file(File(photo), fit: BoxFit.cover)
                        : const ColoredBox(color: AppColors.moss, child: Center(child: Icon(Icons.local_florist, color: AppColors.emerald, size: 45))),
                    )),
                    const SizedBox(height: 8),
                    Text(plant.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(plant.scientificName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                    Row(children: [
                      SizedBox(width: 34, height: 34, child: CircularProgressIndicator(value: plant.health / 100, strokeWidth: 4, color: healthColor, backgroundColor: healthColor.withValues(alpha: .16))),
                      const SizedBox(width: 8),
                      Text('Saúde ${plant.health}%', style: TextStyle(color: healthColor, fontWeight: FontWeight.w600)),
                    ]),
                    const Spacer(),
                    Text(plant.careTasks.where((task) => task.isOverdue).isNotEmpty
                      ? '${plant.careTasks.where((task) => task.isOverdue).length} cuidados atrasados'
                      : plant.nextTask, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                  ])),
                )));
              },
            ),
      ),
      const SizedBox(height: 16),
      const Card(child: ListTile(leading: Icon(Icons.sensors, color: AppColors.emerald), title: Text('Sensores de solo'), subtitle: Text('Integração ainda não conectada.'))),
      const Card(child: ListTile(leading: Icon(Icons.cloud, color: AppColors.emerald), title: Text('Clima do Jardim'), subtitle: Text('Integração ainda não conectada.'))),
    ]);
  }
}

Color _healthColor(int health) => health < 35 ? AppColors.danger : health < 70 ? AppColors.amber : AppColors.emerald;

class PlantsPage extends StatelessWidget {
  const PlantsPage({super.key, required this.plants, required this.loading});
  final List<Plant> plants;
  final bool loading;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Plantas'), actions: [
      IconButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddPlantPage())), icon: const Icon(Icons.add)),
    ]),
    body: loading ? const Center(child: CircularProgressIndicator())
      : plants.isEmpty ? const Center(child: Text('Nenhuma planta cadastrada.'))
      : ListView(children: plants.map((plant) => ListTile(
        leading: CircleAvatar(
          backgroundImage: plant.imagePath != null && File(plant.imagePath!).existsSync() ? FileImage(File(plant.imagePath!)) : null,
          child: plant.imagePath == null || !File(plant.imagePath!).existsSync() ? const Icon(Icons.local_florist) : null,
        ),
        title: Text(plant.name), subtitle: Text(plant.scientificName),
        trailing: Text('${plant.health}%', style: TextStyle(color: _healthColor(plant.health))),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantDetailPage(plant: plant))),
      )).toList()),
  );
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Configurações')),
    body: ListView(children: const [
      ListTile(leading: Icon(Icons.person), title: Text('Perfil')),
      ListTile(leading: Icon(Icons.notifications), title: Text('Notificações')),
      ListTile(leading: Icon(Icons.info), title: Text('Sobre')),
    ]),
  );
}
