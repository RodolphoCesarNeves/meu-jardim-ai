class PlantAnalysis {
  const PlantAnalysis({
    required this.commonName,
    required this.scientificName,
    required this.identificationConfidence,
    required this.healthScore,
    required this.observedSigns,
    required this.possibleIssues,
    required this.careRecommendations,
    required this.uncertainty,
    required this.createdAt,
  });

  final String commonName;
  final String scientificName;
  final int identificationConfidence;
  final int healthScore;
  final List<String> observedSigns;
  final List<String> possibleIssues;
  final List<String> careRecommendations;
  final String uncertainty;
  final DateTime createdAt;

  factory PlantAnalysis.fromJson(Map<String, dynamic> json) {
    int bounded(dynamic value, int fallback) {
      final parsed = value is num ? value.toInt() : int.tryParse('$value');
      return (parsed ?? fallback).clamp(0, 100);
    }
    List<String> strings(dynamic value) => value is List
        ? value.map((item) => item.toString()).toList()
        : const <String>[];
    return PlantAnalysis(
      commonName: (json['commonName'] ?? 'Não identificada').toString(),
      scientificName: (json['scientificName'] ?? 'Não identificada').toString(),
      identificationConfidence: bounded(json['identificationConfidence'], 0),
      healthScore: bounded(json['healthScore'], 0),
      observedSigns: strings(json['observedSigns']),
      possibleIssues: strings(json['possibleIssues']),
      careRecommendations: strings(json['careRecommendations']),
      uncertainty: (json['uncertainty'] ?? 'A imagem não permite uma conclusão segura.').toString(),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, Object?> toJson() => {
    'commonName': commonName,
    'scientificName': scientificName,
    'identificationConfidence': identificationConfidence,
    'healthScore': healthScore,
    'observedSigns': observedSigns,
    'possibleIssues': possibleIssues,
    'careRecommendations': careRecommendations,
    'uncertainty': uncertainty,
    'createdAt': createdAt.toIso8601String(),
  };
}

/// Resultado transportado da tela de IA para o formulário de cadastro.
class PlantAnalysisDraft {
  const PlantAnalysisDraft({required this.analysis, required this.imagePath});
  final PlantAnalysis analysis;
  final String imagePath;
}
