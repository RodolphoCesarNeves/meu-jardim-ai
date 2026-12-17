import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../plants/data/demo_plants.dart';
import '../../diagnosis/presentation/diagnosis_page.dart';
import '../../reminders/presentation/reminders_page.dart';
import 'plant_detail_page.dart';
import 'add_plant_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}
class _HomeShellState extends State<HomeShell> {
  int index = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: IndexedStack(index: index, children: const [DashboardPage(), PlantsPage(), RemindersPage(), SettingsPage()])),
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
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(18), children: [
    const Text('MEU JARDIM', style: TextStyle(color: AppColors.muted, letterSpacing: 2)),
    const Text('Seu espaço verde', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
    const SizedBox(height: 16),
    Card(color: const Color(0xFF3A2A1B), child: ListTile(leading: const Icon(Icons.warning_amber, color: AppColors.amber), title: Text(demoPlants.where((p) => p.overdueDays > 0).length.toString() + ' plantas com tarefas atrasadas'))),
    const SizedBox(height: 18),
    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      const Text('Meu Jardim', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlantsPage())), child: const Text('Ver tudo')),
    ]),
    SizedBox(height: 235, child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: demoPlants.length + 1,
      separatorBuilder: (_, __) => const SizedBox(width: 10),
      itemBuilder: (context, i) {
        if (i == demoPlants.length) return SizedBox(width: 145, child: OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddPlantPage())), icon: const Icon(Icons.add), label: const Text('Adicionar')));
        final p = demoPlants[i];
        return SizedBox(width: 195, child: Card(child: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantDetailPage(plant: p))),
          child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(height: 80, decoration: BoxDecoration(color: AppColors.moss, borderRadius: BorderRadius.circular(12)), child: const Center(child: Icon(Icons.local_florist, color: AppColors.emerald, size: 45))),
            const SizedBox(height: 8), Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(p.scientificName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
            Text('Saúde ' + p.health.toString() + '%', style: TextStyle(color: p.health < 35 ? AppColors.danger : AppColors.emerald)),
            const Spacer(), Text(p.nextTask, maxLines: 2, style: const TextStyle(fontSize: 11)),
            Text(p.overdueDays > 0 ? p.overdueDays.toString() + ' dias de atraso' : 'Em dia', style: const TextStyle(color: AppColors.amber, fontSize: 11)),
          ])),
        )));
      },
    )),
    const SizedBox(height: 16),
    const Card(child: ListTile(leading: Icon(Icons.sensors, color: AppColors.emerald), title: Text('Sensores de solo'), subtitle: Text('Integração ainda não conectada.'))),
    const Card(child: ListTile(leading: Icon(Icons.cloud, color: AppColors.emerald), title: Text('Clima do Jardim'), subtitle: Text('Integração ainda não conectada.'))),
  ]);
}
class PlantsPage extends StatelessWidget {
  const PlantsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Plantas')), body: ListView(children: demoPlants.map((p) => ListTile(title: Text(p.name), subtitle: Text(p.scientificName), trailing: Text(p.health.toString() + '%'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantDetailPage(plant: p)))).toList()));
}
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Configurações')), body: const ListView(children: [ListTile(leading: Icon(Icons.person), title: Text('Perfil')), ListTile(leading: Icon(Icons.notifications), title: Text('Notificações')), ListTile(leading: Icon(Icons.info), title: Text('Sobre'))]));
}
