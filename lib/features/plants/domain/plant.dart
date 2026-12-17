enum PlantEnvironment { indoor, outdoor }
enum GrowingMethod { soil, hydroponic, semiHydroponic }

class Plant {
  const Plant({
    required this.id,
    required this.name,
    required this.scientificName,
    required this.health,
    required this.location,
    required this.nextTask,
    required this.overdueDays,
    this.imagePath,
    this.environment = PlantEnvironment.outdoor,
    this.method = GrowingMethod.soil,
  });

  final String id;
  final String name;
  final String scientificName;
  final int health;
  final String location;
  final String nextTask;
  final int overdueDays;
  final String? imagePath;
  final PlantEnvironment environment;
  final GrowingMethod method;
}
