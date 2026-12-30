enum PlantEnvironment { indoor, outdoor }
enum GrowingMethod { soil, hydroponic, semiHydroponic }

class PlantCareTask {
  const PlantCareTask({
    required this.id,
    required this.title,
    required this.intervalDays,
    required this.nextDueAt,
    this.lastCompletedAt,
    this.previousDueAt,
    this.plannedStartAt,
    this.notes = '',
    this.isCompleted = false,
    this.isRecurring = true,
  }) : assert(intervalDays > 0);

  final String id;
  final String title;
  final int intervalDays;
  final DateTime nextDueAt;
  final DateTime? lastCompletedAt;
  final DateTime? previousDueAt;
  final DateTime? plannedStartAt;
  final String notes;
  final bool isCompleted;
  final bool isRecurring;

  bool get isOverdue => !isCompleted && DateTime.now().isAfter(nextDueAt) && !_sameDay(DateTime.now(), nextDueAt);
  int get overdueDays => isOverdue ? DateTime.now().difference(nextDueAt).inDays : 0;
  bool get isDueToday => !isCompleted && _sameDay(DateTime.now(), nextDueAt);

  PlantCareTask complete([DateTime? completedAt]) {
    final completed = completedAt ?? DateTime.now();
    return copyWith(
      lastCompletedAt: completed,
      previousDueAt: nextDueAt,
      nextDueAt: isRecurring ? completed.add(Duration(days: intervalDays)) : nextDueAt,
      isCompleted: true,
    );
  }

  PlantCareTask reopen() => copyWith(
    nextDueAt: previousDueAt ?? nextDueAt,
    clearLastCompletedAt: true,
    clearPreviousDueAt: true,
    isCompleted: false,
  );

  PlantCareTask copyWith({
    String? title,
    int? intervalDays,
    DateTime? nextDueAt,
    DateTime? lastCompletedAt,
    DateTime? previousDueAt,
    DateTime? plannedStartAt,
    String? notes,
    bool? isCompleted,
    bool? isRecurring,
    bool clearLastCompletedAt = false,
    bool clearPreviousDueAt = false,
  }) => PlantCareTask(
    id: id,
    title: title ?? this.title,
    intervalDays: intervalDays ?? this.intervalDays,
    nextDueAt: nextDueAt ?? this.nextDueAt,
    lastCompletedAt: clearLastCompletedAt ? null : lastCompletedAt ?? this.lastCompletedAt,
    previousDueAt: clearPreviousDueAt ? null : previousDueAt ?? this.previousDueAt,
    plannedStartAt: plannedStartAt ?? this.plannedStartAt,
    notes: notes ?? this.notes,
    isCompleted: isCompleted ?? this.isCompleted,
    isRecurring: isRecurring ?? this.isRecurring,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'intervalDays': intervalDays,
    'nextDueAt': nextDueAt.toIso8601String(),
    'lastCompletedAt': lastCompletedAt?.toIso8601String(),
    'previousDueAt': previousDueAt?.toIso8601String(),
    'plannedStartAt': plannedStartAt?.toIso8601String(),
    'notes': notes,
    'isCompleted': isCompleted,
    'isRecurring': isRecurring,
  };

  factory PlantCareTask.fromJson(Map<String, dynamic> json) => PlantCareTask(
    id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
    title: json['title'] as String? ?? 'Cuidado da planta',
    intervalDays: ((json['intervalDays'] as num?)?.toInt() ?? 7).clamp(1, 3650),
    nextDueAt: DateTime.tryParse(json['nextDueAt'] as String? ?? '') ?? DateTime.now(),
    lastCompletedAt: DateTime.tryParse(json['lastCompletedAt'] as String? ?? ''),
    previousDueAt: DateTime.tryParse(json['previousDueAt'] as String? ?? ''),
    plannedStartAt: DateTime.tryParse(json['plannedStartAt'] as String? ?? ''),
    notes: json['notes'] as String? ?? '',
    isCompleted: json['isCompleted'] as bool? ?? false,
    isRecurring: json['isRecurring'] as bool? ?? true,
  );
}

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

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
    this.photos = const [],
    this.careTasks = const [],
    this.environment = PlantEnvironment.outdoor,
    this.method = GrowingMethod.soil,
    this.potSize = '',
    this.potType = 'Cerâmica',
    this.substrates = const [],
    this.createdAt,
    this.isFruitBearing = false,
    this.fruitingMonths = const [],
    this.harvestMonths = const [],
  }) : assert(health >= 0 && health <= 100), assert(overdueDays >= 0);

  final String id;
  final String name;
  final String scientificName;
  final int health;
  final String location;
  final String nextTask;
  final int overdueDays;
  final String? imagePath;
  final List<String> photos;
  final List<PlantCareTask> careTasks;
  final PlantEnvironment environment;
  final GrowingMethod method;
  final String potSize;
  final String potType;
  final List<String> substrates;
  final DateTime? createdAt;
  final bool isFruitBearing;
  /// Months (1-12) when fruiting begins.
  final List<int> fruitingMonths;
  /// Months (1-12) when fruits are ready to harvest.
  final List<int> harvestMonths;

  List<String> get allPhotos => List.unmodifiable(<String>{
    if (imagePath != null && imagePath!.isNotEmpty) imagePath!,
    ...photos,
  }.toList());

  Plant copyWith({
    String? name, String? scientificName, int? health, String? location,
    String? nextTask, int? overdueDays, String? imagePath, List<String>? photos,
    List<PlantCareTask>? careTasks, PlantEnvironment? environment,
    GrowingMethod? method, String? potSize, String? potType,
    List<String>? substrates, DateTime? createdAt, bool? isFruitBearing,
    List<int>? fruitingMonths, List<int>? harvestMonths,
  }) => Plant(
    id: id, name: name ?? this.name, scientificName: scientificName ?? this.scientificName,
    health: health ?? this.health, location: location ?? this.location,
    nextTask: nextTask ?? this.nextTask, overdueDays: overdueDays ?? this.overdueDays,
    imagePath: imagePath ?? this.imagePath, photos: photos ?? this.photos,
    careTasks: careTasks ?? this.careTasks, environment: environment ?? this.environment,
    method: method ?? this.method, potSize: potSize ?? this.potSize,
    potType: potType ?? this.potType, substrates: substrates ?? this.substrates,
    createdAt: createdAt ?? this.createdAt,
    isFruitBearing: isFruitBearing ?? this.isFruitBearing,
    fruitingMonths: fruitingMonths ?? this.fruitingMonths,
    harvestMonths: harvestMonths ?? this.harvestMonths,
  );

  Map<String, Object?> toJson() => {
    'id': id, 'name': name, 'scientificName': scientificName, 'health': health,
    'location': location, 'nextTask': nextTask, 'overdueDays': overdueDays,
    'imagePath': imagePath, 'photos': photos,
    'careTasks': careTasks.map((task) => task.toJson()).toList(),
    'environment': environment.name, 'method': method.name,
    'potSize': potSize, 'potType': potType, 'substrates': substrates,
    'createdAt': createdAt?.toIso8601String(),
    'isFruitBearing': isFruitBearing,
    'fruitingMonths': isFruitBearing ? fruitingMonths : const <int>[],
    'harvestMonths': isFruitBearing ? harvestMonths : const <int>[],
  };

  factory Plant.fromJson(Map<String, dynamic> json) {
    List<int> months(dynamic value) {
      if (value is! List) return <int>[];
      final result = value
          .whereType<num>()
          .map((month) => month.toInt())
          .where((month) => month >= 1 && month <= 12)
          .toSet()
          .toList();
      result.sort();
      return result;
    }
    final fruitBearing = json['isFruitBearing'] as bool? ?? false;
    return Plant(
      id: json['id'] as String, name: json['name'] as String,
      scientificName: json['scientificName'] as String? ?? '',
      health: ((json['health'] as num?)?.toInt() ?? 100).clamp(0, 100),
      location: json['location'] as String? ?? 'Não informado',
      nextTask: json['nextTask'] as String? ?? 'Nenhuma tarefa',
      overdueDays: ((json['overdueDays'] as num?)?.toInt() ?? 0).clamp(0, 36500),
      imagePath: json['imagePath'] as String?,
      photos: (json['photos'] as List<dynamic>?)?.whereType<String>().toList() ?? const [],
      careTasks: (json['careTasks'] as List<dynamic>?)
          ?.whereType<Map<String, dynamic>>().map(PlantCareTask.fromJson).toList() ?? const [],
      environment: PlantEnvironment.values.firstWhere((v) => v.name == json['environment'], orElse: () => PlantEnvironment.outdoor),
      method: GrowingMethod.values.firstWhere((v) => v.name == json['method'], orElse: () => GrowingMethod.soil),
      potSize: json['potSize'] as String? ?? '', potType: json['potType'] as String? ?? 'Cerâmica',
      substrates: (json['substrates'] as List<dynamic>?)?.whereType<String>().toList() ?? const [],
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
      isFruitBearing: fruitBearing,
      fruitingMonths: fruitBearing ? months(json['fruitingMonths']) : const [],
      harvestMonths: fruitBearing ? months(json['harvestMonths']) : const [],
    );
  }
}
