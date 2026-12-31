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
    bool isCompleted = false,
    this.isRecurring = true,
    this.category = 'Outro',
    this.customDetails = '',
    this.isPaused = false,
  }) : _isCompleted = isCompleted, assert(intervalDays > 0);

  final String id;
  final String title;
  final int intervalDays;
  final DateTime nextDueAt;
  final DateTime? lastCompletedAt;
  final DateTime? previousDueAt;
  final DateTime? plannedStartAt;
  final String notes;
  final bool _isCompleted;
  bool get isCompleted => isRecurring && lastCompletedAt != null
      ? _sameDay(DateTime.now(), lastCompletedAt!)
      : _isCompleted;
  final bool isRecurring;
  final String category;
  final String customDetails;
  final bool isPaused;

  bool get isOverdue => !isPaused && !isCompleted &&
      _calendarDay(DateTime.now()).isAfter(_calendarDay(nextDueAt));
  int get overdueDays => isOverdue
      ? _calendarDay(DateTime.now()).difference(_calendarDay(nextDueAt)).inDays
      : 0;
  bool get isDueToday => !isPaused && !isCompleted &&
      _sameDay(DateTime.now(), nextDueAt);

  PlantCareTask complete([DateTime? completedAt]) {
    final completed = completedAt ?? DateTime.now();
    return copyWith(
      lastCompletedAt: completed,
      previousDueAt: nextDueAt,
      nextDueAt: isRecurring
          ? _calendarDay(completed).add(Duration(days: intervalDays))
          : nextDueAt,
      isCompleted: true,
      isPaused: false,
    );
  }

  PlantCareTask reopen() => copyWith(
    nextDueAt: previousDueAt ?? nextDueAt,
    clearLastCompletedAt: true,
    clearPreviousDueAt: true,
    isCompleted: false,
  );

  PlantCareTask pause() => copyWith(isPaused: true);
  PlantCareTask resume() => copyWith(isPaused: false);
  /// Adia o cuidado pelo número de dias informado.
  /// Se já venceu ou vence hoje, conta a partir de hoje (não da data vencida).
  /// Se ainda está no futuro, preserva o comportamento de somar ao vencimento atual.
  PlantCareTask postpone(Duration duration, {DateTime? from}) {
    final today = _calendarDay(from ?? DateTime.now());
    final currentDue = _calendarDay(nextDueAt);
    final base = currentDue.isAfter(today) ? currentDue : today;
    final postponedDate = base.add(Duration(days: duration.inDays));
    return copyWith(
      nextDueAt: postponedDate,
      isPaused: false,
      isCompleted: false,
      clearLastCompletedAt: true,
      clearPreviousDueAt: true,
    );
  }

  PlantCareTask copyWith({
    String? title, int? intervalDays, DateTime? nextDueAt,
    DateTime? lastCompletedAt, DateTime? previousDueAt, DateTime? plannedStartAt,
    String? notes, bool? isCompleted, bool? isRecurring, String? category,
    String? customDetails, bool? isPaused,
    bool clearLastCompletedAt = false, bool clearPreviousDueAt = false,
  }) => PlantCareTask(
    id: id, title: title ?? this.title, intervalDays: intervalDays ?? this.intervalDays,
    nextDueAt: nextDueAt ?? this.nextDueAt,
    lastCompletedAt: clearLastCompletedAt ? null : lastCompletedAt ?? this.lastCompletedAt,
    previousDueAt: clearPreviousDueAt ? null : previousDueAt ?? this.previousDueAt,
    plannedStartAt: plannedStartAt ?? this.plannedStartAt,
    notes: notes ?? this.notes, isCompleted: isCompleted ?? this.isCompleted,
    isRecurring: isRecurring ?? this.isRecurring, category: category ?? this.category,
    customDetails: customDetails ?? this.customDetails, isPaused: isPaused ?? this.isPaused,
  );

  Map<String, Object?> toJson() => {
    'id': id, 'title': title, 'intervalDays': intervalDays,
    'nextDueAt': nextDueAt.toIso8601String(),
    'lastCompletedAt': lastCompletedAt?.toIso8601String(),
    'previousDueAt': previousDueAt?.toIso8601String(),
    'plannedStartAt': plannedStartAt?.toIso8601String(),
    'notes': notes, 'isCompleted': _isCompleted, 'isRecurring': isRecurring,
    'category': category, 'customDetails': customDetails, 'isPaused': isPaused,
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
    category: json['category'] as String? ?? 'Outro',
    customDetails: json['customDetails'] as String? ?? '',
    isPaused: json['isPaused'] as bool? ?? false,
  );
}

class PlantDiaryEntry {
  const PlantDiaryEntry({
    required this.id, required this.title, required this.category,
    required this.occurredAt, this.note = '',
  });
  final String id;
  final String title;
  final String category;
  final DateTime occurredAt;
  final String note;

  PlantDiaryEntry copyWith({String? title, String? category, DateTime? occurredAt, String? note}) =>
    PlantDiaryEntry(id: id, title: title ?? this.title, category: category ?? this.category,
      occurredAt: occurredAt ?? this.occurredAt, note: note ?? this.note);

  Map<String, Object?> toJson() => {
    'id': id, 'title': title, 'category': category,
    'occurredAt': occurredAt.toIso8601String(), 'note': note,
  };

  factory PlantDiaryEntry.fromJson(Map<String, dynamic> json) => PlantDiaryEntry(
    id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
    title: json['title'] as String? ?? 'Cuidado registrado',
    category: json['category'] as String? ?? 'Outro',
    occurredAt: DateTime.tryParse(json['occurredAt'] as String? ?? '') ?? DateTime.now(),
    note: json['note'] as String? ?? '',
  );
}

List<int> _parseMonths(dynamic value) => value is List
    ? (value.whereType<num>().map((month) => month.toInt()).where((month) => month >= 1 && month <= 12).toSet().toList()..sort())
    : const <int>[];

DateTime _calendarDay(DateTime value) => DateTime(value.year, value.month, value.day);

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

class Plant {
  const Plant({
    required this.id, required this.name, required this.scientificName,
    required this.health, required this.location, required this.nextTask,
    required this.overdueDays, this.imagePath, this.photos = const [],
    this.careTasks = const [], this.diaryEntries = const [],
    this.environment = PlantEnvironment.outdoor, this.method = GrowingMethod.soil,
    this.potSize = '', this.potType = 'Cerâmica', this.substrates = const [],
    this.createdAt, this.archivedAt,
    this.isFruitBearing = false,
    this.fruitingMonths = const [], this.harvestMonths = const [],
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
  final List<PlantDiaryEntry> diaryEntries;
  final PlantEnvironment environment;
  final GrowingMethod method;
  final String potSize;
  final String potType;
  final List<String> substrates;
  final DateTime? createdAt;
  final DateTime? archivedAt;
  final bool isFruitBearing;
  final List<int> fruitingMonths;
  final List<int> harvestMonths;
  bool get isArchived => archivedAt != null;

  List<String> get allPhotos => List.unmodifiable(<String>{
    if (imagePath != null && imagePath!.isNotEmpty) imagePath!, ...photos,
  }.toList());

  Plant copyWith({
    String? name, String? scientificName, int? health, String? location,
    String? nextTask, int? overdueDays, String? imagePath, List<String>? photos,
    List<PlantCareTask>? careTasks, List<PlantDiaryEntry>? diaryEntries,
    PlantEnvironment? environment, GrowingMethod? method, String? potSize,
    String? potType, List<String>? substrates, DateTime? createdAt,
    DateTime? archivedAt, bool clearArchivedAt = false,
    bool? isFruitBearing, List<int>? fruitingMonths, List<int>? harvestMonths,
  }) => Plant(
    id: id, name: name ?? this.name, scientificName: scientificName ?? this.scientificName,
    health: health ?? this.health, location: location ?? this.location,
    nextTask: nextTask ?? this.nextTask, overdueDays: overdueDays ?? this.overdueDays,
    imagePath: imagePath ?? this.imagePath, photos: photos ?? this.photos,
    careTasks: careTasks ?? this.careTasks, diaryEntries: diaryEntries ?? this.diaryEntries,
    environment: environment ?? this.environment, method: method ?? this.method,
    potSize: potSize ?? this.potSize, potType: potType ?? this.potType,
    substrates: substrates ?? this.substrates, createdAt: createdAt ?? this.createdAt,
    archivedAt: clearArchivedAt ? null : archivedAt ?? this.archivedAt,
    isFruitBearing: isFruitBearing ?? this.isFruitBearing,
    fruitingMonths: fruitingMonths ?? this.fruitingMonths,
    harvestMonths: harvestMonths ?? this.harvestMonths,
  );

  Map<String, Object?> toJson() => {
    'id': id, 'name': name, 'scientificName': scientificName, 'health': health,
    'location': location, 'nextTask': nextTask, 'overdueDays': overdueDays,
    'imagePath': imagePath, 'photos': photos,
    'careTasks': careTasks.map((task) => task.toJson()).toList(),
    'diaryEntries': diaryEntries.map((entry) => entry.toJson()).toList(),
    'environment': environment.name, 'method': method.name,
    'potSize': potSize, 'potType': potType, 'substrates': substrates,
    'createdAt': createdAt?.toIso8601String(), 'archivedAt': archivedAt?.toIso8601String(),
    'isFruitBearing': isFruitBearing,
    'fruitingMonths': isFruitBearing ? fruitingMonths : const <int>[],
    'harvestMonths': isFruitBearing ? harvestMonths : const <int>[], 
  };

  factory Plant.fromJson(Map<String, dynamic> json) => Plant(
    id: json['id'] as String, name: json['name'] as String,
    scientificName: json['scientificName'] as String? ?? '',
    health: ((json['health'] as num?)?.toInt() ?? 100).clamp(0, 100),
    location: json['location'] as String? ?? 'Não informado',
    nextTask: json['nextTask'] as String? ?? 'Nenhuma tarefa',
    overdueDays: ((json['overdueDays'] as num?)?.toInt() ?? 0).clamp(0, 36500),
    imagePath: json['imagePath'] as String?,
    photos: (json['photos'] as List<dynamic>?)?.whereType<String>().toList() ?? const [],
    careTasks: (json['careTasks'] as List<dynamic>?)?.whereType<Map<String, dynamic>>().map(PlantCareTask.fromJson).toList() ?? const [],
    diaryEntries: (json['diaryEntries'] as List<dynamic>?)?.whereType<Map<String, dynamic>>().map(PlantDiaryEntry.fromJson).toList() ?? const [],
    environment: PlantEnvironment.values.firstWhere((v) => v.name == json['environment'], orElse: () => PlantEnvironment.outdoor),
    method: GrowingMethod.values.firstWhere((v) => v.name == json['method'], orElse: () => GrowingMethod.soil),
    potSize: json['potSize'] as String? ?? '', potType: json['potType'] as String? ?? 'Cerâmica',
    substrates: (json['substrates'] as List<dynamic>?)?.whereType<String>().toList() ?? const [],
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
    archivedAt: DateTime.tryParse(json['archivedAt'] as String? ?? ''),
    isFruitBearing: json['isFruitBearing'] as bool? ?? false,
    fruitingMonths: (json['isFruitBearing'] as bool? ?? false) ? _parseMonths(json['fruitingMonths']) : const [],
    harvestMonths: (json['isFruitBearing'] as bool? ?? false) ? _parseMonths(json['harvestMonths']) : const [],
  );
}
