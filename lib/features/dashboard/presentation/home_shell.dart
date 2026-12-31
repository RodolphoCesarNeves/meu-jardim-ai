import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../plants/data/plant_providers.dart';
import '../../plants/domain/plant.dart';
import '../../reminders/presentation/reminders_page.dart';
import 'plant_detail_page.dart';
import 'add_plant_page.dart';
import 'settings_page.dart';
import 'plant_archive_page.dart';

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
      DashboardPage(plants: store.plants.where((plant) => !plant.isArchived).toList(), loading: store.isLoading, error: store.error),
      PlantsPage(plants: store.plants.where((plant) => !plant.isArchived).toList(), loading: store.isLoading),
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
    final dueToday = plants.fold<int>(0, (sum, plant) => sum + plant.careTasks.where((task) => task.isDueToday).length);
    return ListView(padding: const EdgeInsets.all(18), children: [
      const Text('MEU JARDIM', style: TextStyle(color: AppColors.muted, letterSpacing: 2)),
      const Text('Seu espaço verde', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: AppColors.amber))),
      const SizedBox(height: 16),
      if (loading) const LinearProgressIndicator(),
      if (!loading) _GardenStatsOverview(plants: plants),
      if (!loading) Card(color: const Color(0xFF3A2A1B), child: ListTile(
        leading: const Icon(Icons.notifications_active, color: AppColors.amber),
        title: Text('$overdue cuidados atrasados'),
        subtitle: Text('$dueToday cuidados previstos para hoje'),
      )),
      _FruitCalendarOverview(plants: plants),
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
    ]);
  }
}



class _GardenStatsOverview extends StatelessWidget {
  const _GardenStatsOverview({required this.plants});

  final List<Plant> plants;

  @override
  Widget build(BuildContext context) {
    final overdueTasks = plants.fold<int>(
      0,
      (total, plant) => total + plant.careTasks.where((task) => task.isOverdue).length,
    );
    final plantsNeedingAttention = plants.where((plant) =>
      plant.health < 70 || plant.careTasks.any((task) => task.isOverdue),
    ).length;
    final averageHealth = plants.isEmpty
        ? 0
        : (plants.fold<int>(0, (total, plant) => total + plant.health) / plants.length).round();
    final fruitBearing = plants.where((plant) => plant.isFruitBearing).length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(children: [
              Icon(Icons.insights_outlined, color: AppColors.emerald),
              SizedBox(width: 8),
              Text('Visão geral do jardim',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _GardenMetric(
                label: 'Plantas',
                value: plants.length.toString(),
                icon: Icons.local_florist_outlined,
              )),
              const SizedBox(width: 8),
              Expanded(child: _GardenMetric(
                label: 'Saúde média',
                value: '$averageHealth%',
                icon: Icons.favorite_outline,
              )),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _GardenMetric(
                label: 'Precisam de atenção',
                value: plantsNeedingAttention.toString(),
                icon: Icons.health_and_safety_outlined,
              )),
              const SizedBox(width: 8),
              Expanded(child: _GardenMetric(
                label: 'Frutíferas',
                value: fruitBearing.toString(),
                icon: Icons.spa_outlined,
              )),
            ]),
            if (overdueTasks > 0) ...[
              const SizedBox(height: 10),
              Row(children: [
                const Icon(Icons.warning_amber_rounded,
                    color: AppColors.amber, size: 18),
                const SizedBox(width: 6),
                Expanded(child: Text(
                  '${overdueTasks} ${overdueTasks == 1 ? 'cuidado atrasado' : 'cuidados atrasados'}',
                  style: const TextStyle(color: AppColors.amber, fontWeight: FontWeight.w600),
                )),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}

class _GardenMetric extends StatelessWidget {
  const _GardenMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: AppColors.moss.withValues(alpha: .55),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(children: [
      Icon(icon, color: AppColors.emerald, size: 20),
      const SizedBox(width: 8),
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11),
              maxLines: 2, overflow: TextOverflow.ellipsis),
        ],
      )),
    ]),
  );
}

class _FruitCalendarOverview extends StatefulWidget {
  const _FruitCalendarOverview({required this.plants});
  final List<Plant> plants;

  @override
  State<_FruitCalendarOverview> createState() => _FruitCalendarOverviewState();
}

class _FruitCalendarOverviewState extends State<_FruitCalendarOverview> {
  static const _months = [
    'Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun',
    'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez',
  ];
  late int _selectedMonth = DateTime.now().month;

  List<Plant> _plantsForMonth({required bool harvest}) => widget.plants
      .where((plant) => plant.isFruitBearing &&
          (harvest ? plant.harvestMonths : plant.fruitingMonths)
              .contains(_selectedMonth))
      .toList();

  Widget _monthGroup({
    required String title,
    required List<Plant> plants,
    required IconData icon,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        Icon(icon, size: 18, color: AppColors.emerald),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      ]),
      if (plants.isEmpty)
        const Padding(
          padding: EdgeInsets.only(left: 26, top: 6, bottom: 10),
          child: Text('Nenhuma planta cadastrada para este período.',
              style: TextStyle(color: AppColors.muted)),
        )
      else
        ...plants.map((plant) => ListTile(
          dense: true,
          contentPadding: const EdgeInsets.only(left: 22),
          leading: const Icon(Icons.local_florist, size: 19),
          title: Text(plant.name),
          subtitle: Text(plant.scientificName,
              maxLines: 1, overflow: TextOverflow.ellipsis),
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => PlantDetailPage(plant: plant))),
        )),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final fruiting = _plantsForMonth(harvest: false);
    final harvest = _plantsForMonth(harvest: true);
    final fruitBearingCount = widget.plants.where((plant) => plant.isFruitBearing).length;
    if (fruitBearingCount == 0) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(children: [
              Icon(Icons.calendar_month, color: AppColors.emerald),
              SizedBox(width: 8),
              Expanded(child: Text('Calendário de frutificação e colheita',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
            ]),
            const SizedBox(height: 4),
            const Text('Selecione um mês para consultar os períodos das suas plantas.',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 5,
              runSpacing: 4,
              children: List.generate(_months.length, (index) {
                final month = index + 1;
                return ChoiceChip(
                  label: Text(_months[index]),
                  selected: _selectedMonth == month,
                  onSelected: (_) => setState(() => _selectedMonth = month),
                  visualDensity: VisualDensity.compact,
                );
              }),
            ),
            const Divider(height: 20),
            _monthGroup(title: 'Início da frutificação', plants: fruiting,
                icon: Icons.spa_outlined),
            _monthGroup(title: 'Colheita', plants: harvest,
                icon: Icons.shopping_basket_outlined),
          ],
        ),
      ),
    );
  }
}

Color _healthColor(int health) => health < 35 ? AppColors.danger : health < 70 ? AppColors.amber : AppColors.emerald;

class PlantsPage extends StatefulWidget {
  const PlantsPage({super.key, required this.plants, required this.loading});
  final List<Plant> plants;
  final bool loading;

  @override
  State<PlantsPage> createState() => _PlantsPageState();
}

class _PlantsPageState extends State<PlantsPage> {
  final _searchController = TextEditingController();
  String _filter = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Plant> get _visiblePlants {
    final query = _searchController.text.trim().toLowerCase();
    return widget.plants.where((plant) {
      final matchesQuery = query.isEmpty ||
          plant.name.toLowerCase().contains(query) ||
          plant.scientificName.toLowerCase().contains(query) ||
          plant.location.toLowerCase().contains(query);
      final matchesFilter = switch (_filter) {
        'fruit' => plant.isFruitBearing,
        'attention' => plant.health < 70 ||
            plant.careTasks.any((task) => task.isOverdue),
        _ => true,
      };
      return matchesQuery && matchesFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visiblePlants = _visiblePlants;
    return Scaffold(
      appBar: AppBar(title: const Text('Plantas'), actions: [
        IconButton(tooltip: 'Arquivo e lixeira', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlantArchivePage())), icon: const Icon(Icons.archive_outlined)),
        IconButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddPlantPage())), icon: const Icon(Icons.add)),
      ]),
      body: widget.loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Buscar por nome, espécie ou local',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Limpar busca',
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close),
                          ),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  children: [
                    _filterChip('all', 'Todas'),
                    _filterChip('fruit', 'Frutíferas'),
                    _filterChip('attention', 'Precisam de atenção'),
                  ],
                ),
              ),
              Expanded(
                child: visiblePlants.isEmpty
                    ? Center(
                        child: Text(widget.plants.isEmpty
                            ? 'Nenhuma planta cadastrada.'
                            : 'Nenhuma planta encontrada.'),
                      )
                    : ListView(
                        children: visiblePlants.map((plant) => ListTile(
                          leading: CircleAvatar(
                            backgroundImage: plant.imagePath != null && File(plant.imagePath!).existsSync() ? FileImage(File(plant.imagePath!)) : null,
                            child: plant.imagePath == null || !File(plant.imagePath!).existsSync() ? const Icon(Icons.local_florist) : null,
                          ),
                          title: Text(plant.name),
                          subtitle: Text('${plant.scientificName} • ${plant.location}'),
                          trailing: Text('${plant.health}%', style: TextStyle(color: _healthColor(plant.health))),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantDetailPage(plant: plant))),
                        )).toList(),
                      ),
              ),
            ]),
    );
  }

  Widget _filterChip(String value, String label) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: _filter == value,
      onSelected: (_) => setState(() => _filter = value),
    ),
  );
}
