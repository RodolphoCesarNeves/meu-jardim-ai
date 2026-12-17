import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../plants/data/plant_providers.dart';
import '../../plants/domain/plant.dart';
import '../../diagnosis/presentation/diagnosis_page.dart';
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
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DiagnosisPage())),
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
    final overdue = plants.where((plant) => plant.overdueDays > 0).length;
    return ListView(padding: const EdgeInsets.all(18), children: [
      const Text('MEU JARDIM', style: TextStyle(color: AppColors.muted, letterSpacing: 2)),
      const Text('Seu espaço verde', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: AppColors.amber))),
      const SizedBox(height: 16),
      if (loading) const LinearProgressIndicator(),
      if (!loading) Card(
        color: const Color(0xFF3A2A1B),
        child: ListTile(
          leading: const Icon(Icons.warning_amber, color: AppColors.amber),
          title: Text('$overdue plantas com tarefas atrasadas'),
        ),
      ),
      const SizedBox(height: 18),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('Meu Jardim', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantsPage(plants: plants, loading: loading))), child: const Text('Ver tudo')),
      ]),
      SizedBox(
        height: 260,
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : plants.isEmpty
                ? const Center(child: Text('Nenhuma planta cadastrada.'))
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: plants.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, i) {
                      if (i == plants.length) {
                        return SizedBox(
                          width: 145,
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddPlantPage())),
                            icon: const Icon(Icons.add),
                            label: const Text('Adicionar'),
                          ),
                        );
                      }
                      final plant = plants[i];
                      return SizedBox(
                        width: 195,
                        child: Card(
                          child: InkWell(
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantDetailPage(plant: plant))),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Container(
                                  height: 80,
                                  decoration: BoxDecoration(color: AppColors.moss, borderRadius: BorderRadius.circular(12)),
                                  child: const Center(child: Icon(Icons.local_florist, color: AppColors.emerald, size: 45)),
                                ),
                                const SizedBox(height: 8),
                                Text(plant.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text(plant.scientificName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                                Text('Saúde ${plant.health}%', style: TextStyle(color: plant.health < 35 ? AppColors.danger : AppColors.emerald)),
                                const Spacer(),
                                Text(plant.nextTask, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                                Text(plant.overdueDays > 0 ? '${plant.overdueDays} dias de atraso' : 'Em dia', style: const TextStyle(color: AppColors.amber, fontSize: 11)),
                              ]),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
      ),
      const SizedBox(height: 16),
      const Card(child: ListTile(leading: Icon(Icons.sensors, color: AppColors.emerald), title: Text('Sensores de solo'), subtitle: Text('Integração ainda não conectada.'))),
      const Card(child: ListTile(leading: Icon(Icons.cloud, color: AppColors.emerald), title: Text('Clima do Jardim'), subtitle: Text('Integração ainda não conectada.'))),
    ]);
  }
}

class PlantsPage extends StatelessWidget {
  const PlantsPage({super.key, required this.plants, required this.loading});
  final List<Plant> plants;
  final bool loading;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Plantas'), actions: [
      IconButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddPlantPage())), icon: const Icon(Icons.add)),
    ]),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : plants.isEmpty
            ? const Center(child: Text('Nenhuma planta cadastrada.'))
            : ListView(
                children: plants.map((plant) => ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.local_florist)),
                  title: Text(plant.name),
                  subtitle: Text(plant.scientificName),
                  trailing: Text('${plant.health}%'),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantDetailPage(plant: plant))),
                )).toList(),
              ),
  );
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Configurações')),
    body: ListView(children: [
      ListTile(leading: Icon(Icons.person), title: Text('Perfil')),
      ListTile(leading: Icon(Icons.notifications), title: Text('Notificações')),
      ListTile(leading: Icon(Icons.info), title: Text('Sobre')),
    ]),
  );
}
