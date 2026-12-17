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
    this.potSize = '',
    this.potType = 'Cerâmica',
    this.substrates = const [],
    this.createdAt,
  }) : assert(health >= 0 && health <= 100),
       assert(overdueDays >= 0);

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
  final String potSize;
  final String potType;
  final List<String> substrates;
  final DateTime? createdAt;

  Plant copyWith({
    String? name,
    String? scientificName,
    int? health,
    String? location,
    String? nextTask,
    int? overdueDays,
    String? imagePath,
    PlantEnvironment? environment,
    GrowingMethod? method,
    String? potSize,
    String? potType,
    List<String>? substrates,
    DateTime? createdAt,
  }) => Plant(
    id: id,
    name: name ?? this.name,
    scientificName: scientificName ?? this.scientificName,
    health: health ?? this.health,
    location: location ?? this.location,
    nextTask: nextTask ?? this.nextTask,
    overdueDays: overdueDays ?? this.overdueDays,
    imagePath: imagePath ?? this.imagePath,
    environment: environment ?? this.environment,
    method: method ?? this.method,
    potSize: potSize ?? this.potSize,
    potType: potType ?? this.potType,
    substrates: substrates ?? this.substrates,
    createdAt: createdAt ?? this.createdAt,
  );

  Map<String, Object?> toJson() => {
    'id': id, 'name': name, 'scientificName': scientificName,
    'health': health, 'location': location, 'nextTask': nextTask,
    'overdueDays': overdueDays, 'imagePath': imagePath,
    'environment': environment.name, 'method': method.name,
    'potSize': potSize, 'potType': potType, 'substrates': substrates,
    'createdAt': createdAt?.toIso8601String(),
  };

  factory Plant.fromJson(Map<String, dynamic> json) => Plant(
    id: json['id'] as String,
    name: json['name'] as String,
    scientificName: (json['scientificName'] as String?) ?? '',
    health: (json['health'] as num?)?.toInt() ?? 100,
    location: (json['location'] as String?) ?? 'Não informado',
    nextTask: (json['nextTask'] as String?) ?? 'Nenhuma tarefa',
    overdueDays: (json['overdueDays'] as num?)?.toInt() ?? 0,
    imagePath: json['imagePath'] as String?,
    environment: PlantEnvironment.values.firstWhere(
      (value) => value.name == json['environment'],
      orElse: () => PlantEnvironment.outdoor,
    ),
    method: GrowingMethod.values.firstWhere(
      (value) => value.name == json['method'],
      orElse: () => GrowingMethod.soil,
    ),
    potSize: (json['potSize'] as String?) ?? '',
    potType: (json['potType'] as String?) ?? 'Cerâmica',
    substrates: (json['substrates'] as List<dynamic>?)?.cast<String>() ?? const [],
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
  );
}
